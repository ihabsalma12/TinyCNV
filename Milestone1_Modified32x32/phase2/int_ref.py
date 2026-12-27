"""Bit-exact integer reference model of W4A4 TinyCNV (CMP627 Phase 2 golden model).

It reads ONLY the exported integer files (export/weights/*.mem + export/params.json), so
it also proves those files are correct. The RTL must match this model bit for bit.

Integer pipeline per hidden layer (conv or FC1):
    acc[m]  = sum_c,r,s  w_int[m,c,r,s] * x_int[c, y+r-1, x+s-1]      (int32, zero padding)
    act[m]  = number of thresholds passed:
                dir = 0:  sum_k [acc >= T[m,k]]      (k = 1..15)
                dir = 1:  sum_k [acc <= T[m,k]]      (channel whose folded BN slope is negative)
    pool    = 2x2 max over act (conv layers only)
FC2:  logits = acc + bias_int (int32);  prediction = argmax(logits).

The thresholds fold BatchNorm, the activation scale and the rounding of Brevitas'
QuantReLU into 15 integer compares per channel, the same structure FINN's MultiThreshold
uses, so no multiplier, divider or square root is needed after the MAC array.

File formats (all $readmemh friendly, one value per line, hex, two's complement):
    <layer>_w.mem     4-bit signed weights, 1 hex digit.  conv: [M][C][3][3], fc: [OUT][IN]
                      (FC1 IN index = PyTorch flatten of C x H x W: c*16 + h*4 + w)
    <layer>_thr.mem   int32 thresholds, 8 hex digits, [M][15] with k = 1..15
    <layer>_dir.mem   1 hex digit per channel (0: acc >= T, 1: acc <= T)
    fc2_bias.mem      int32, 8 hex digits, [10]
    golden/*/input.mem         uint8 pixels, 2 hex digits, [3][32][32]
    golden/*/<l>_acc.mem       int32 accumulators before requantisation, [M][H][W] (full res)
    golden/*/<l>_act.mem       4-bit activations after thresholds, before pooling, [M][H][W]
    golden/*/<l>_pool.mem      4-bit activations after 2x2 max pool, [M][H/2][W/2]
    golden/*/fc1_act.mem, fc2_logits.mem (int32), label.txt
"""
import json
import os

import numpy as np
# torch is imported lazily inside the model methods, so the .mem helpers (used by
# hw/scripts/pack_mem.py) need only numpy.

HIDDEN = ["conv1", "conv2", "conv3", "fc1"]


# --------------------------------------------------------------------------- .mem I/O
def to_hex(vals, digits):
    """Two's complement hex strings, one per value."""
    vals = np.asarray(vals, dtype=np.int64).ravel()
    mask = (1 << (4 * digits)) - 1
    return "\n".join(format(int(v) & mask, f"0{digits}x") for v in vals) + "\n"


def write_mem(path, vals, digits):
    with open(path, "w") as fh:
        fh.write(to_hex(vals, digits))


def read_mem(path, digits, signed):
    with open(path) as fh:
        raw = np.array([int(l, 16) for l in fh.read().split()], dtype=np.int64)
    if signed:
        bits = 4 * digits
        raw = np.where(raw >= (1 << (bits - 1)), raw - (1 << bits), raw)
    return raw


# --------------------------------------------------------------------------- model
class IntRef:
    def __init__(self, export_dir):
        self.dir = export_dir
        with open(os.path.join(export_dir, "params.json")) as fh:
            self.p = json.load(fh)
        wd = os.path.join(export_dir, "weights")
        self.w, self.thr, self.dirn = {}, {}, {}
        for name in self.p["layer_order"]:
            L = self.p["layers"][name]
            self.w[name] = read_mem(os.path.join(wd, f"{name}_w.mem"), 1, True).reshape(L["weight_shape"])
            if name in HIDDEN:
                self.thr[name] = read_mem(os.path.join(wd, f"{name}_thr.mem"), 8, True).reshape(L["cout"], 15)
                self.dirn[name] = read_mem(os.path.join(wd, f"{name}_dir.mem"), 1, False)
        self.bias = read_mem(os.path.join(wd, "fc2_bias.mem"), 8, True)

    # exact integer conv: float64 holds every partial sum exactly (|acc| << 2^53)
    @staticmethod
    def conv_acc(x, w):
        import torch
        import torch.nn.functional as F
        y = F.conv2d(torch.from_numpy(x).double(), torch.from_numpy(w).double(), padding=1)
        return torch.round(y).to(torch.int64).numpy()

    @staticmethod
    def fc_acc(x, w):
        import torch
        y = torch.from_numpy(x).double() @ torch.from_numpy(w).double().T
        return torch.round(y).to(torch.int64).numpy()

    def requant(self, name, acc):
        """acc: [N, M, ...] int64 -> 4-bit activations via 15 thresholds per channel."""
        T, d = self.thr[name], self.dirn[name]
        shp = (1, -1) + (1,) * (acc.ndim - 2)
        out = np.zeros_like(acc)
        for k in range(15):
            tk = T[:, k].reshape(shp)
            ge = acc >= tk
            le = acc <= tk
            out += np.where(d.reshape(shp) == 0, ge, le)
        return out

    @staticmethod
    def maxpool(a):
        n, c, h, w = a.shape
        return a.reshape(n, c, h // 2, 2, w // 2, 2).max(axis=(3, 5))

    def forward(self, x_uint8, keep=True):
        """x_uint8: [N,3,32,32] integer input codes. Returns dict of every stage."""
        st = {"input": x_uint8.astype(np.int64)}
        x = st["input"]
        for name in ("conv1", "conv2", "conv3"):
            acc = self.conv_acc(x, self.w[name])
            act = self.requant(name, acc)
            x = self.maxpool(act)
            if keep:
                st[f"{name}_acc"], st[f"{name}_act"] = acc, act
            st[f"{name}_pool"] = x
        flat = x.reshape(x.shape[0], -1)
        acc = self.fc_acc(flat, self.w["fc1"])
        a1 = self.requant("fc1", acc)
        if keep:
            st["fc1_acc"] = acc
        st["fc1_act"] = a1
        st["fc2_logits"] = self.fc_acc(a1, self.w["fc2"]) + self.bias.reshape(1, -1)
        st["pred"] = st["fc2_logits"].argmax(1)
        return st


if __name__ == "__main__":
    import argparse
    ap = argparse.ArgumentParser(description="Run the integer reference on the golden vectors")
    ap.add_argument("--export", default="export")
    a = ap.parse_args()
    ref = IntRef(a.export)
    gdir = os.path.join(a.export, "golden")
    ok = bad = 0
    for img in sorted(os.listdir(gdir)):
        d = os.path.join(gdir, img)
        if not os.path.isdir(d):          # e.g. .DS_Store on macOS
            continue
        x = read_mem(os.path.join(d, "input.mem"), 2, False).reshape(1, 3, 32, 32)
        st = ref.forward(x)
        for key, digits, signed in [("conv1_acc", 8, True), ("conv1_act", 1, False), ("conv1_pool", 1, False),
                                    ("conv2_acc", 8, True), ("conv2_act", 1, False), ("conv2_pool", 1, False),
                                    ("conv3_acc", 8, True), ("conv3_act", 1, False), ("conv3_pool", 1, False),
                                    ("fc1_acc", 8, True), ("fc1_act", 1, False), ("fc2_logits", 8, True)]:
            g = read_mem(os.path.join(d, f"{key}.mem"), digits, signed)
            same = np.array_equal(g, st[key].ravel())
            ok += same
            bad += not same
            if not same:
                print(f"{img} {key}: MISMATCH")
    print(f"golden files re-checked: {ok} stage files match, {bad} differ")
