"""Analytical workload profiling, Roofline and Amdahl model for TinyCNV (CMP627 Phase 1).

Pure Python (no torch needed). Produces results/workload.json, which the interactive
page and plots.py read, plus readable tables on stdout.

Definitions (state these in the paper):
  MACs        = Cout * H * W * Cin * K * K for conv (H, W = conv output, before pooling),
                Cout * Cin for FC.  Ops = 2 * MACs (one multiply + one add).
  Aux ops     = BN (1 mul + 1 add per pre-pool element, 0 once folded), ReLU (1 compare
                per element), 2x2 MaxPool (3 compares per pooled output). Reported but
                not used in the Roofline, as is conventional.
  Compulsory  = bytes that must cross DRAM if each fused layer (conv+BN+ReLU+pool) runs
  traffic       once per batch: weights + BN values read once, input activations read
                once and output activations written once per image.
                bytes(B) = W_bytes + BN_bytes + B * (in_bytes + out_bytes).
  BatchNorm   = folded at inference into one scale and one shift per channel, each stored
                as 32 bits (2 x 4 B per channel); FC2 keeps its 10 biases. This is the team
                convention of the Phase 1 workload document.
  OI          = ops / compulsory bytes  [Ops/Byte].
  Eager traffic (FP32 only) models unfused PyTorch eager mode: conv writes the full
                pre-pool map, BN and ReLU each read+write it, pool reads it.
  Roofline    = attainable = min(peak_compute, OI * DRAM_BW).
  Time model  = t_layer = max(ops / peak, bytes / BW); plus host-to-device copy of the
                input and device-to-host copy of the logits over PCIe.
  Amdahl      = speedup ceiling 1 / (1 - f) when the accelerated fraction f becomes free.
"""
import json
import os

from tinycnv import LAYERS

# Datasheet peaks (dense, no structured sparsity). Sources in README.md.
GPUS = {
    "T4": dict(label="NVIDIA T4 (Colab / Kaggle)", fp32_tflops=8.1, int8_tops=130.0,
               int4_tops=260.0, dram_gbs=320.0, pcie_gbs=32.0, tdp_w=70),
    "L4": dict(label="NVIDIA L4", fp32_tflops=30.3, int8_tops=242.5, int4_tops=None,
               dram_gbs=300.0, pcie_gbs=64.0, tdp_w=72),
    "A100-40GB": dict(label="NVIDIA A100 40GB", fp32_tflops=19.5, int8_tops=624.0,
                      int4_tops=1248.0, dram_gbs=1555.0, pcie_gbs=64.0, tdp_w=250),
}

# Bytes per element for each numeric format.
FORMATS = {
    #           weight  hidden act  network input  logits  bias
    "FP32": dict(w=4.0, a=4.0, inp=4.0, logit=4.0, bias=4.0, compute="fp32"),
    "INT8": dict(w=1.0, a=1.0, inp=1.0, logit=4.0, bias=4.0, compute="int8"),
    "W4A4": dict(w=0.5, a=0.5, inp=1.0, logit=4.0, bias=4.0, compute="int4"),
}


def layer_counts():
    """Shape-only quantities (format independent)."""
    rows = []
    for i, L in enumerate(LAYERS):
        r = dict(name=L["name"], kind=L["kind"], cin=L["cin"], cout=L["cout"])
        if L["kind"] == "conv":
            hw, phw = L["hw"], L["pool_hw"]
            r["weights"] = L["cout"] * L["cin"] * 9
            r["macs"] = L["cout"] * hw * hw * L["cin"] * 9
            r["in_elems"] = L["cin"] * (hw * hw)            # input map = previous pooled map
            r["pre_pool_elems"] = L["cout"] * hw * hw
            r["out_elems"] = L["cout"] * phw * phw
            r["aux_ops_bn"] = 2 * r["pre_pool_elems"]
            r["aux_ops_relu"] = r["pre_pool_elems"]
            r["aux_ops_pool"] = 3 * r["out_elems"]
            r["shape_in"] = f"{L['cin']}x{hw}x{hw}"
            r["shape_out"] = f"{L['cout']}x{phw}x{phw}"
            r["shape_conv"] = f"{L['cout']}x{hw}x{hw}"
        else:
            r["weights"] = L["cout"] * L["cin"]
            r["macs"] = L["cout"] * L["cin"]
            r["in_elems"] = L["cin"]
            r["pre_pool_elems"] = L["cout"]
            r["out_elems"] = L["cout"]
            r["aux_ops_bn"] = 2 * L["cout"] if L["name"] != "fc2" else 0
            r["aux_ops_relu"] = L["cout"] if L["name"] != "fc2" else 0
            r["aux_ops_pool"] = 0
            r["shape_in"] = str(L["cin"])
            r["shape_out"] = str(L["cout"])
            r["shape_conv"] = str(L["cout"])
        has_bn = L["name"] != "fc2"
        r["bn_learnable"] = 2 * L["cout"] if has_bn else 0     # gamma, beta
        r["bn_buffers"] = 2 * L["cout"] if has_bn else 0       # running mean, var
        r["bias"] = L["cout"] if L["name"] == "fc2" else 0     # trained bias
        r["folded_bias"] = 2 * L["cout"] if has_bn else L["cout"]  # BN scale+shift, or FC2 bias
        r["learnable_params"] = r["weights"] + r["bn_learnable"] + r["bias"]
        r["deployed_params"] = r["weights"] + r["folded_bias"]
        r["ops"] = 2 * r["macs"]
        r["aux_ops"] = r["aux_ops_bn"] + r["aux_ops_relu"] + r["aux_ops_pool"]
        r["first"] = i == 0
        r["last"] = i == len(LAYERS) - 1
        rows.append(r)
    return rows


def layer_bytes(r, fmt, batch=1):
    f = FORMATS[fmt]
    a_in = f["inp"] if r["first"] else f["a"]
    a_out = f["logit"] if r["last"] else f["a"]
    w_bytes = r["weights"] * f["w"]
    b_bytes = r["folded_bias"] * f["bias"]
    in_b = r["in_elems"] * a_in
    out_b = r["out_elems"] * a_out
    return dict(weight_bytes=w_bytes, bias_bytes=b_bytes, in_bytes=in_b, out_bytes=out_b,
                total=w_bytes + b_bytes + batch * (in_b + out_b))


def eager_bytes_fp32(r, batch=1):
    """Unfused PyTorch eager traffic (FP32): conv, BN, ReLU and pool each touch DRAM."""
    w = r["weights"] * 4 + r["folded_bias"] * 4
    if r["kind"] == "conv":
        per_img = 4 * (r["in_elems"] + 5 * r["pre_pool_elems"] + r["out_elems"])
    elif r["name"] == "fc1":
        per_img = 4 * (r["in_elems"] + 5 * r["out_elems"])      # linear w, BN r/w, ReLU r/w
    else:
        per_img = 4 * (r["in_elems"] + r["out_elems"])
    return w + batch * per_img


def peak_ops(gpu, fmt):
    g = GPUS[gpu]
    c = FORMATS[fmt]["compute"]
    if c == "fp32":
        return g["fp32_tflops"] * 1e12, "FP32 CUDA cores"
    if c == "int4" and g["int4_tops"]:
        return g["int4_tops"] * 1e12, "INT4 Tensor Cores"
    return g["int8_tops"] * 1e12, "INT8 Tensor Cores"


def roofline(gpu, fmt, rows, batch=1):
    g = GPUS[gpu]
    peak, peak_label = peak_ops(gpu, fmt)
    bw = g["dram_gbs"] * 1e9
    pts, t_layers = [], {}
    for r in rows:
        ops = r["ops"] * batch
        by = layer_bytes(r, fmt, batch)["total"]
        oi = ops / by
        att = min(peak, oi * bw)
        t = max(ops / peak, by / bw)
        t_layers[r["name"]] = t
        pts.append(dict(name=r["name"], ops=ops, bytes=by, oi=oi, attainable_ops=att,
                        bound="compute" if oi * bw >= peak else "memory", t_s=t))
    f = FORMATS[fmt]
    h2d = batch * 3 * 32 * 32 * f["inp"] / (g["pcie_gbs"] * 1e9)
    d2h = batch * 10 * f["logit"] / (g["pcie_gbs"] * 1e9)
    total = sum(t_layers.values()) + h2d + d2h
    conv_t = sum(t_layers[n] for n in ("conv1", "conv2", "conv3"))
    fc_t = t_layers["fc1"] + t_layers["fc2"]
    f_conv, f_convfc = conv_t / total, (conv_t + fc_t) / total
    return dict(
        gpu=gpu, fmt=fmt, batch=batch, peak_ops=peak, peak_label=peak_label, bw=bw,
        ridge_oi=peak / bw, points=pts, h2d_s=h2d, d2h_s=d2h, total_s=total,
        f_conv=f_conv, f_convfc=f_convfc,
        amdahl_conv=1 / (1 - f_conv), amdahl_convfc=1 / (1 - f_convfc),
    )


def main(out_dir="results"):
    rows = layer_counts()
    tot = lambda k: sum(r[k] for r in rows)
    out = dict(layers=rows, gpus=GPUS, formats=FORMATS, totals={}, per_format={}, roofline={})
    for k in ("weights", "macs", "ops", "aux_ops", "learnable_params", "deployed_params",
              "bn_buffers"):
        out["totals"][k] = tot(k)

    for fmt in FORMATS:
        per = []
        for r in rows:
            b1 = layer_bytes(r, fmt, 1)
            b64 = layer_bytes(r, fmt, 64)["total"]
            per.append(dict(name=r["name"], **b1, oi_b1=r["ops"] / b1["total"],
                            bytes_b64=b64, oi_b64=64 * r["ops"] / b64))
        weights = sum(p["weight_bytes"] + p["bias_bytes"] for p in per)
        f = FORMATS[fmt]
        img, logit = 3 * 1024 * f["inp"], 10 * f["logit"]
        net_b1 = weights + img + logit                      # whole net fused on chip
        out["per_format"][fmt] = dict(
            layers=per, model_bytes=weights,
            layerwise_bytes_b1=sum(p["total"] for p in per),
            layerwise_bytes_b64=sum(p["bytes_b64"] for p in per),
            fused_net_bytes_b1=net_b1,
            fused_net_oi_b1=out["totals"]["ops"] / net_b1,
            fused_net_oi_b64=64 * out["totals"]["ops"] / (weights + 64 * (img + logit)),
        )
    out["eager_fp32"] = [dict(name=r["name"], bytes_b1=eager_bytes_fp32(r, 1),
                              oi_b1=r["ops"] / eager_bytes_fp32(r, 1)) for r in rows]

    for gpu in GPUS:
        for fmt in FORMATS:
            for b in (1, 64):
                out["roofline"][f"{gpu}|{fmt}|{b}"] = roofline(gpu, fmt, rows, b)

    os.makedirs(out_dir, exist_ok=True)
    with open(os.path.join(out_dir, "workload.json"), "w") as fh:
        json.dump(out, fh, indent=1)
    report(out)
    return out


def report(out):
    rows = out["layers"]
    T = out["totals"]
    print("\n=== Layer counts (format independent) ===")
    print(f"{'layer':6} {'in':>9} {'out':>8} {'weights':>8} {'MACs':>10} {'MAC%':>6} {'aux ops':>8}")
    for r in rows:
        print(f"{r['name']:6} {r['shape_in']:>9} {r['shape_out']:>8} {r['weights']:>8,} "
              f"{r['macs']:>10,} {100*r['macs']/T['macs']:>5.1f}% {r['aux_ops']:>8,}")
    print(f"{'total':6} {'':>9} {'':>8} {T['weights']:>8,} {T['macs']:>10,} {'100%':>6} {T['aux_ops']:>8,}")
    print(f"Ops = 2*MACs = {T['ops']:,} ({T['ops']/1e6:.3f} MOPs/image); "
          f"learnable params {T['learnable_params']:,}; deployed (BN folded) {T['deployed_params']:,}")
    for fmt, pf in out["per_format"].items():
        print(f"\n=== {fmt}: compulsory traffic and operational intensity ===")
        print(f"{'layer':6} {'W bytes':>9} {'in B':>7} {'out B':>7} {'total B1':>9} {'OI B1':>7} {'OI B64':>7}")
        for p in pf["layers"]:
            print(f"{p['name']:6} {p['weight_bytes']+p['bias_bytes']:>9,.0f} {p['in_bytes']:>7,.0f} "
                  f"{p['out_bytes']:>7,.0f} {p['total']:>9,.0f} {p['oi_b1']:>7.2f} {p['oi_b64']:>7.2f}")
        print(f"model bytes {pf['model_bytes']:,.0f}; whole-net fused OI: "
              f"B1 {pf['fused_net_oi_b1']:.1f}, B64 {pf['fused_net_oi_b64']:.1f} Ops/B")
    print("\n=== Roofline time model and Amdahl ceilings ===")
    for key, rf in out["roofline"].items():
        bounds = " ".join(f"{p['name']}:{p['bound'][0]}" for p in rf["points"])
        print(f"{key:18} ridge {rf['ridge_oi']:7.1f} Ops/B | f_conv {rf['f_conv']*100:5.1f}% "
              f"f_conv+fc {rf['f_convfc']*100:5.1f}% | Amdahl conv {rf['amdahl_conv']:6.2f}x "
              f"conv+fc {rf['amdahl_convfc']:6.2f}x | {bounds}")


if __name__ == "__main__":
    main()
