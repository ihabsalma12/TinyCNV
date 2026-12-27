#!/usr/bin/env python3
"""Check and summarise the zero-operand counters printed by the RTL testbench.

For every golden image this recomputes, from the exported integer files only, what each
counter in rtl/zg_stats.sv must read for the 8x8 output-stationary schedule:
    en     enabled PE slots           real   MACs of the network
    pad0   real MACs on a padding 0   data0  real MACs on a stored zero activation
    wz     real MACs with a != 0 and w == 0
    gated  enabled slots with a == 0 (what pe.sv skips when ZERO_GATE = 1)
and compares it with the ZSTAT lines. It also checks pe_skip (read from the PE instances):
it must equal gated for a ZERO_GATE = 1 build and 0 for a ZERO_GATE = 0 build.

    python3 scripts/zero_stats.py --export ../export --log zstats_ZG1.txt --zg 1
Needs numpy only.
"""
import argparse, json, os, re, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", ".."))
from int_ref import read_mem  # noqa: E402

ROWS = COLS = 8
NAMES = ["conv1", "conv2", "conv3", "fc1", "fc2"]
KEYS = ["en", "real", "pad0", "data0", "wz", "gated"]


def load_weights(export):
    p = json.load(open(os.path.join(export, "params.json")))
    w = {}
    for name in p["layer_order"]:
        w[name] = read_mem(os.path.join(export, "weights", f"{name}_w.mem"), 1, True
                           ).reshape(p["layers"][name]["weight_shape"])
    return w


def conv_counts(x, w):
    """x: [C][H][W] uint input of the layer, w: [M][C][3][3]."""
    C, H, W = x.shape
    M = w.shape[0]
    mt = -(-M // ROWS)
    xp = np.zeros((C, H + 2, W + 2), dtype=np.int64)
    xp[:, 1:-1, 1:-1] = x
    inb = np.zeros((C, H + 2, W + 2), dtype=np.int64)
    inb[:, 1:-1, 1:-1] = 1
    # per (c, r, s): number of output pixels whose operand is in bounds / in bounds and zero / non-zero
    n_in = np.zeros((C, 3, 3), np.int64); n_z = np.zeros((C, 3, 3), np.int64)
    for r in range(3):
        for s in range(3):
            win_x = xp[:, r:r + H, s:s + W]; win_b = inb[:, r:r + H, s:s + W]
            n_in[:, r, s] = win_b.sum(axis=(1, 2))
            n_z[:, r, s] = ((win_x == 0) & (win_b == 1)).sum(axis=(1, 2))
    n_nz = n_in - n_z
    real = M * C * 9 * H * W
    pad0 = M * int((H * W - n_in).sum())
    data0 = M * int(n_z.sum())
    wz = int(((w == 0) * n_nz[None]).sum())
    en = mt * (H * W // COLS) * C * 9 * ROWS * COLS      # compute cycles x 64
    idle_zero = (mt * ROWS - M) * (pad0 + data0) // M if M else 0
    gated = pad0 + data0 + idle_zero
    return dict(en=en, real=real, pad0=pad0, data0=data0, wz=wz, gated=gated)


def fc_counts(x, w):
    """x: [IN] input vector, w: [OUT][IN]. FC runs on column 0, one input per cycle."""
    M, IN = w.shape
    mt = -(-M // ROWS)
    z = int((x == 0).sum())
    en = mt * IN * ROWS * COLS
    real = M * IN
    data0 = M * z
    wz = int(((w == 0) & (x[None, :] != 0)).sum())
    idle_rows = mt * ROWS - M
    gated = mt * IN * ROWS * (COLS - 1) + (M + idle_rows) * z   # idle columns always see a 0
    return dict(en=en, real=real, pad0=0, data0=data0, wz=wz, gated=gated)


def expected(img_dir, w):
    x0 = read_mem(os.path.join(img_dir, "input.mem"), 2, False).reshape(3, 32, 32)
    p1 = read_mem(os.path.join(img_dir, "conv1_pool.mem"), 1, False).reshape(16, 16, 16)
    p2 = read_mem(os.path.join(img_dir, "conv2_pool.mem"), 1, False).reshape(32, 8, 8)
    p3 = read_mem(os.path.join(img_dir, "conv3_pool.mem"), 1, False).reshape(-1)
    a4 = read_mem(os.path.join(img_dir, "fc1_act.mem"), 1, False).reshape(-1)
    return [conv_counts(x0, w["conv1"]), conv_counts(p1, w["conv2"]), conv_counts(p2, w["conv3"]),
            fc_counts(p3, w["fc1"]), fc_counts(a4, w["fc2"])]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--export", required=True)
    ap.add_argument("--log", required=True, help="file with the ZSTAT lines of run_sim.sh")
    ap.add_argument("--zg", type=int, choices=[0, 1], required=True)
    ap.add_argument("--json", default=None, help="write the summed counters here")
    a = ap.parse_args()

    w = load_weights(a.export)
    pat = re.compile(r"ZSTAT (.+?) L(\d) " + " ".join(rf"{k}=(\d+)" for k in KEYS) + r" pe_skip=(\d+)")
    rtl, skip = {}, {}
    for line in open(a.log):
        m = pat.search(line)
        if m:
            img, l = m.group(1), int(m.group(2))
            rtl.setdefault(img, [None] * 5)[l] = {k: int(m.group(3 + i)) for i, k in enumerate(KEYS)}
            skip.setdefault(img, [None] * 5)[l] = int(m.group(9))
    if not rtl:
        sys.exit("no ZSTAT lines found in " + a.log)

    bad = 0
    tot = [{k: 0 for k in KEYS} for _ in range(5)]
    for img in sorted(rtl):
        exp = expected(img, w)
        for l in range(5):
            for k in KEYS:
                if rtl[img][l][k] != exp[l][k]:
                    bad += 1
                    print(f"  COUNTER MISMATCH {img} {NAMES[l]} {k}: rtl {rtl[img][l][k]} expected {exp[l][k]}")
                tot[l][k] += rtl[img][l][k]
            want_skip = rtl[img][l]["gated"] if a.zg else 0
            if skip[img][l] != want_skip:
                bad += 1
                print(f"  PE_SKIP MISMATCH {img} {NAMES[l]}: pe_skip {skip[img][l]} expected {want_skip}")
    n = len(rtl)
    print(f"zero-operand counters: {n} images, {bad} mismatches against the golden data (ZERO_GATE={a.zg})")

    def pct(x, y):
        return f"{100.0 * x / y:6.2f}%" if y else "   n/a"
    hdr = f"{'layer':6} {'real MACs':>11} {'pad zero':>9} {'data zero':>9} {'a=0 total':>9} {'w=0 only':>9} {'en slots':>11} {'gated':>8}"
    print(f"sums over {n} images (percent of real MACs; gated = percent of enabled PE slots)")
    print(hdr)
    S = {k: 0 for k in KEYS}
    for l in range(5):
        t = tot[l]
        for k in KEYS:
            S[k] += t[k]
        print(f"{NAMES[l]:6} {t['real']:11d} {pct(t['pad0'], t['real']):>9} {pct(t['data0'], t['real']):>9} "
              f"{pct(t['pad0'] + t['data0'], t['real']):>9} {pct(t['wz'], t['real']):>9} {t['en']:11d} {pct(t['gated'], t['en']):>8}")
    print(f"{'total':6} {S['real']:11d} {pct(S['pad0'], S['real']):>9} {pct(S['data0'], S['real']):>9} "
          f"{pct(S['pad0'] + S['data0'], S['real']):>9} {pct(S['wz'], S['real']):>9} {S['en']:11d} {pct(S['gated'], S['en']):>8}")
    if a.json:
        json.dump(dict(images=n, zero_gate=a.zg, mismatches=bad,
                       layers={NAMES[l]: tot[l] for l in range(5)}, total=S), open(a.json, "w"), indent=1)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
