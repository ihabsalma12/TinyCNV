"""Unified artifact export from ONE Brevitas W4A4 checkpoint (spec section 2.2).

    python export.py --ckpt ../phase1/ckpt/w4a4.pt --golden 16 --verify 10000

Writes export/:
  pytorch/w4a4_state_dict.pt     (a) PyTorch weights for GPU benchmarking
  weights/*.mem, golden/img*/    (b) integer .mem init files + golden layer-by-layer vectors
  qonnx/tinycnv_w4a4.onnx        (c) QONNX graph for FINN (export only; FINN does the cleanup)
  params.json                    scales, layouts, integer ranges, accumulator bounds
  report.json                    integer reference vs Brevitas agreement, accuracy, sparsity

BatchNorm is folded into 15 integer thresholds per output channel (see int_ref.py).
Derivation, with s_in = input activation scale, s_w = weight scale, s_out = QuantReLU scale:
    z(acc) = A*acc + B,  A = gamma*s_in*s_w/sqrt(var+eps),  B = beta - gamma*mean/sqrt(var+eps)
    act    = clamp(round(z / s_out), 0, 15)
    act >= k  <=>  z >= (k - 0.5)*s_out  <=>  acc >= T_k  (A > 0, T_k = ceil(((k-0.5)*s_out - B)/A))
                                         <=>  acc <= T_k  (A < 0, T_k = floor(...))
Rounding ties (z/s_out exactly k - 0.5) are where Brevitas rounds half to even; the
verification below counts any element where the integer model and Brevitas differ.

--calibrate-random builds an untrained model, runs a few train-mode passes on random
images to set BatchNorm statistics and quantiser scales, and flips some BN gammas
negative. It exists only to test this pipeline without a trained checkpoint; its
accuracy is meaningless.
"""
import argparse
import json
import os
import sys

import numpy as np
import torch

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "phase1"))
from tinycnv import build_model  # noqa: E402

from int_ref import HIDDEN, IntRef, write_mem  # noqa: E402

INT32_MIN, INT32_MAX = -(2 ** 31), 2 ** 31 - 1


def scalar(t):
    t = t.detach().reshape(-1)
    assert t.numel() == 1, "expected a per-tensor scale"
    return float(t[0])


# --------------------------------------------------------------------------- data
def load_images(args):
    """Returns uint8 pixels [N,3,32,32] and labels."""
    if args.synthetic:
        g = torch.Generator().manual_seed(0)
        x = torch.randint(0, 256, (args.n_images, 3, 32, 32), generator=g, dtype=torch.uint8)
        y = torch.randint(0, 10, (args.n_images,), generator=g)
        return x, y
    import torchvision
    ds = torchvision.datasets.CIFAR10(args.data, train=False, download=True)
    x = torch.tensor(ds.data).permute(0, 3, 1, 2).contiguous()
    return x[: args.n_images], torch.tensor(ds.targets)[: args.n_images]


# --------------------------------------------------------------------------- Brevitas probes
@torch.no_grad()
def brevitas_stages(model, pix_u8):
    """Run Brevitas and capture the integer tensors it produces at every quantiser."""
    cap = {}

    def grab(name):
        def hook(m, i, o):
            cap[name] = o
        return hook

    hs = [model.inp.register_forward_hook(grab("input"))]
    for n in ("conv1", "conv2", "conv3"):
        blk = getattr(model, n)
        hs.append(blk[2].register_forward_hook(grab(f"{n}_act")))
        hs.append(blk[3].register_forward_hook(grab(f"{n}_pool")))
    hs.append(model.fc1[3].register_forward_hook(grab("fc1_act")))
    logits = model(pix_u8.float() / 255.0)
    for h in hs:
        h.remove()
    out = {k: v.int().to(torch.int64).numpy() for k, v in cap.items()}
    scales = {k: scalar(v.scale) for k, v in cap.items()}
    return out, scales, logits.numpy()


def thresholds(A, B, s_out, levels=15):
    """Per-channel thresholds (float64 math on the float32 parameters)."""
    M = A.shape[0]
    T = np.zeros((M, levels), dtype=np.int64)
    d = np.zeros(M, dtype=np.int64)
    for m in range(M):
        a, b = float(A[m]), float(B[m])
        for k in range(1, levels + 1):
            edge = (k - 0.5) * s_out
            if a > 0:
                t = np.ceil((edge - b) / a)
            elif a < 0:
                t = np.floor((edge - b) / a)
                d[m] = 1
            else:  # constant output channel
                c = min(max(round(b / s_out), 0), levels)
                t = INT32_MIN if k <= c else INT32_MAX
            T[m, k - 1] = int(min(max(t, INT32_MIN), INT32_MAX))
    return T, d


def fold(bn, s_in, s_w):
    sd = torch.sqrt(bn.running_var.detach().double() + bn.eps)
    g, beta, mu = bn.weight.detach().double(), bn.bias.detach().double(), bn.running_mean.detach().double()
    A = (g * s_in * s_w / sd).numpy()
    B = (beta - g * mu / sd).numpy()
    return A, B


@torch.no_grad()
def calibrate_random(model, steps=30):
    model.train()
    g = torch.Generator().manual_seed(1)
    for _ in range(steps):
        model(torch.randint(0, 256, (64, 3, 32, 32), generator=g).float() / 255.0)
    for n in ("conv1", "conv2", "conv3"):
        bn = getattr(model, n)[1]
        bn.weight[::5] *= -1  # exercise the negative-slope (dir = 1) path
    model.fc1[2].weight[::7] *= -1
    model.eval()


# --------------------------------------------------------------------------- main
@torch.no_grad()
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ckpt", default="../phase1/ckpt/w4a4.pt")
    ap.add_argument("--out", default="export")
    ap.add_argument("--data", default="./data")
    ap.add_argument("--golden", type=int, default=16, help="images written as golden vectors")
    ap.add_argument("--n-images", type=int, default=10000, help="images used for verification and stats")
    ap.add_argument("--synthetic", action="store_true", help="random images instead of CIFAR-10")
    ap.add_argument("--calibrate-random", action="store_true", help="pipeline test without a checkpoint")
    args = ap.parse_args()

    model = build_model("w4a4")
    if args.calibrate_random:
        calibrate_random(model)
        source = "random weights, calibrated on random images (pipeline test only)"
    else:
        model.load_state_dict(torch.load(args.ckpt, map_location="cpu"))
        source = os.path.abspath(args.ckpt)
    model.eval()
    os.makedirs(os.path.join(args.out, "weights"), exist_ok=True)
    os.makedirs(os.path.join(args.out, "pytorch"), exist_ok=True)
    torch.save(model.state_dict(), os.path.join(args.out, "pytorch", "w4a4_state_dict.pt"))

    pix, labels = load_images(args)
    probe, scales, _ = brevitas_stages(model, pix[:64])

    # ---- integer parameters
    s = {"input": scales["input"]}
    for n in ("conv1", "conv2", "conv3"):
        s[n] = scales[f"{n}_act"]
    s["fc1"] = scales["fc1_act"]
    prev = {"conv1": "input", "conv2": "conv1", "conv3": "conv2", "fc1": "conv3", "fc2": "fc1"}
    mods = {"conv1": model.conv1[0], "conv2": model.conv2[0], "conv3": model.conv3[0],
            "fc1": model.fc1[1], "fc2": model.fc2[0]}
    bns = {"conv1": model.conv1[1], "conv2": model.conv2[1], "conv3": model.conv3[1], "fc1": model.fc1[2]}
    params = dict(source=source, layer_order=list(mods), scales={}, layers={},
                  formats=dict(weight="4-bit signed, two's complement, 1 hex digit per line",
                               activation="4-bit unsigned, 1 hex digit per line",
                               input="8-bit unsigned, 2 hex digits per line",
                               acc_thr_bias_logits="int32 two's complement, 8 hex digits per line",
                               dir="1 hex digit per channel: 0 means acc >= T counts, 1 means acc <= T counts",
                               layout_conv_w="[M][C][3][3]", layout_fc_w="[OUT][IN], FC1 IN = c*16+h*4+w",
                               layout_maps="[C][H][W]", layout_thr="[M][15], k = 1..15"))
    wd = os.path.join(args.out, "weights")
    for n, m in mods.items():
        qw = m.quant_weight()
        w_int = qw.int().to(torch.int64).numpy()
        s_w = scalar(qw.scale)
        s_in = s[prev[n]]
        write_mem(os.path.join(wd, f"{n}_w.mem"), w_int, 1)
        L = dict(weight_shape=list(w_int.shape), cout=int(w_int.shape[0]),
                 weight_min=int(w_int.min()), weight_max=int(w_int.max()),
                 weight_zero_fraction=float((w_int == 0).mean()), s_w=s_w, s_in=s_in)
        if n in HIDDEN:
            A, B = fold(bns[n], s_in, s_w)
            T, d = thresholds(A, B, s[n])
            write_mem(os.path.join(wd, f"{n}_thr.mem"), T, 8)
            write_mem(os.path.join(wd, f"{n}_dir.mem"), d, 1)
            L.update(s_out=s[n], negative_slope_channels=int(d.sum()))
        else:
            bias_int = torch.round(m.bias.detach().double() / (s_in * s_w)).to(torch.int64).numpy()
            write_mem(os.path.join(wd, "fc2_bias.mem"), bias_int, 8)
            L.update(bias_min=int(bias_int.min()), bias_max=int(bias_int.max()))
        params["layers"][n] = L
    params["scales"] = s
    params["input_codes"] = dict(min=int(probe["input"].min()), max=int(probe["input"].max()))

    # worst-case accumulator magnitude from the actual integer ranges
    a_max = {"conv1": 255, "conv2": 15, "conv3": 15, "fc1": 15, "fc2": 15}
    for n, L in params["layers"].items():
        fan_in = int(np.prod(L["weight_shape"][1:]))
        wmax = max(abs(L["weight_min"]), abs(L["weight_max"]))
        bound = fan_in * wmax * a_max[n] + (max(abs(L.get("bias_min", 0)), abs(L.get("bias_max", 0))))
        L.update(fan_in=fan_in, acc_worst_case=bound, acc_bits_signed=int(np.ceil(np.log2(bound + 1))) + 1)
    with open(os.path.join(args.out, "params.json"), "w") as fh:
        json.dump(params, fh, indent=1)

    # ---- verify the integer model (reading the files just written) against Brevitas
    ref = IntRef(args.out)
    keys = ["input", "conv1_act", "conv1_pool", "conv2_act", "conv2_pool",
            "conv3_act", "conv3_pool", "fc1_act"]
    mism = {k: 0 for k in keys}
    elems = {k: 0 for k in keys}
    agree_pred = correct_ref = correct_bv = 0
    logit_err = 0
    acc_max = {n: 0 for n in mods}
    zeros = {n: 0 for n in mods}
    nin = {n: 0 for n in mods}
    feed = {"conv1": "input", "conv2": "conv1_pool", "conv3": "conv2_pool", "fc1": "conv3_pool", "fc2": "fc1_act"}
    s_fc2 = params["layers"]["fc2"]["s_in"] * params["layers"]["fc2"]["s_w"]
    for i in range(0, len(pix), 500):
        xb, yb = pix[i:i + 500], labels[i:i + 500].numpy()
        bv, _, bv_logits = brevitas_stages(model, xb)
        st = ref.forward(bv["input"])
        for k in keys:
            mism[k] += int((st[k] != bv[k]).sum())
            elems[k] += st[k].size
        bv_pred = bv_logits.argmax(1)
        agree_pred += int((st["pred"] == bv_pred).sum())
        correct_ref += int((st["pred"] == yb).sum())
        correct_bv += int((bv_pred == yb).sum())
        logit_err = max(logit_err, float(np.abs(bv_logits / s_fc2 - st["fc2_logits"]).max()))
        for n in mods:
            acc_key = "fc2_logits" if n == "fc2" else f"{n}_acc"
            acc_max[n] = max(acc_max[n], int(np.abs(st[acc_key]).max()))
            src = st[feed[n]]
            zeros[n] += int((src == 0).sum())
            nin[n] += src.size
    N = len(pix)
    report = dict(
        images=N, source=source,
        stage_mismatches={k: dict(mismatching=mism[k], elements=elems[k]) for k in keys},
        prediction_agreement=agree_pred / N,
        top1_int_ref=100 * correct_ref / N, top1_brevitas=100 * correct_bv / N,
        max_abs_logit_difference_in_lsb=logit_err,
        observed_max_abs_acc=acc_max,
        input_zero_fraction={n: zeros[n] / nin[n] for n in mods},
    )
    with open(os.path.join(args.out, "report.json"), "w") as fh:
        json.dump(report, fh, indent=1)

    # ---- golden vectors for the RTL testbenches
    gd = os.path.join(args.out, "golden")
    st = ref.forward(brevitas_stages(model, pix[: args.golden])[0]["input"])
    spec = [("input", 2), ("conv1_acc", 8), ("conv1_act", 1), ("conv1_pool", 1), ("conv2_acc", 8),
            ("conv2_act", 1), ("conv2_pool", 1), ("conv3_acc", 8), ("conv3_act", 1), ("conv3_pool", 1),
            ("fc1_acc", 8), ("fc1_act", 1), ("fc2_logits", 8)]
    for j in range(args.golden):
        d = os.path.join(gd, f"img{j:03d}")
        os.makedirs(d, exist_ok=True)
        for k, digits in spec:
            write_mem(os.path.join(d, f"{k}.mem"), st[k][j], digits)
        with open(os.path.join(d, "label.txt"), "w") as fh:
            fh.write(f"label {int(labels[j])}\npred {int(st['pred'][j])}\n")

    # ---- QONNX for FINN
    try:
        from brevitas.export import export_qonnx
        os.makedirs(os.path.join(args.out, "qonnx"), exist_ok=True)
        twin = build_model("w4a4", brevitas_int32_bias=True)   # same weights, exporter-friendly FC2 bias
        twin.load_state_dict(model.state_dict())
        twin.eval()
        export_qonnx(twin, torch.rand(1, 3, 32, 32), os.path.join(args.out, "qonnx", "tinycnv_w4a4.onnx"))
        report["qonnx"] = "ok"
    except Exception as e:  # keep the RTL artifacts even if the ONNX exporter is missing
        report["qonnx"] = f"failed: {e}"
    with open(os.path.join(args.out, "report.json"), "w") as fh:
        json.dump(report, fh, indent=1)

    print(json.dumps({k: v for k, v in report.items() if k != "source"}, indent=1))
    print(json.dumps({n: {k: L[k] for k in ("weight_min", "weight_max", "fan_in", "acc_worst_case",
                                            "acc_bits_signed")} for n, L in params["layers"].items()}, indent=1))


if __name__ == "__main__":
    main()
