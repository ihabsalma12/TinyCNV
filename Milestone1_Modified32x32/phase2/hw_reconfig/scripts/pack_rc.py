"""Pack the exported integer weights into the memory layout of the synthesisable rc_top.sv.

    python3 scripts/pack_rc.py --export ../export --out <dir>

Needs only numpy (reads export/weights/*.mem and params.json through ../int_ref.py).

Files written (all $readmemh, hex, one word per line):
  wb<k>.mem   k = 0..15   weight bank of sub-array k, 4-bit words, depth 2,736:
                          address = OFF[L] + (j * C + c) * 9 + r * 3 + s holds W_L[k * MPER + j][c][r][s]
                          OFF = 0 (conv1: 432), 432 (conv2: 1,152), 1,584 (conv3: 1,152); 0 where
                          sub-array k is not used by layer L.
  thr<g>.mem  g = 0..3    thresholds + dir for drain column group g (pooled columns 4g..4g+3),
                          48 words of 301 bits: bits [t*20 +: 20] = threshold t (t = 0..14),
                          bit 300 = dir. Entry L * 16 + n:
                            conv1: n = j            channel j
                            conv2: n = kr * 8 + j   channel (kr * 2 + (g >> 1)) * 8 + j   (kr = 0, 1)
                            conv3: n = kr * 4 + j   channel (kr * 4 + g) * 4 + j          (kr = 0..3)
  fc1_w.mem   1,024 words of 256 bits: bits [m*4 +: 4] = W_fc1[m][c] for input c
  fc2_w.mem   64 words of 40 bits:     bits [m*4 +: 4] = W_fc2[m][c]
  fc1_thr.mem 64 * 15 words of 20 bits;  fc1_dir.mem 64 bits;  fc2_bias.mem 10 words of 32 bits
  conv1_dir.mem, conv2_dir.mem, conv3_dir.mem   1 bit per channel (pooling min/max per sub-array)

Thresholds are clamped to the 20-bit signed range [-2^19, 2^19 - 1]. That is exact: no sum can
reach it (worst |conv1| = 27 * 7 * 255 = 48,195, worst |fc1| = 1,024 * 7 * 15 = 107,520 < 2^19), so a
clamped threshold gives the same compare result as the original. The script checks those bounds.
"""
import argparse
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", ".."))
from int_ref import read_mem  # noqa: E402

TW = 20
LO, HI = -(1 << (TW - 1)), (1 << (TW - 1)) - 1
LAYERS = {"conv1": (3, 16, 16), "conv2": (16, 32, 8), "conv3": (32, 64, 4)}   # C, M, MPER
OFF = {"conv1": 0, "conv2": 432, "conv3": 1584}
DEPTH = 2736


def hexw(v, bits):
    return format(int(v) & ((1 << bits) - 1), f"0{(bits + 3) // 4}x")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--export", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    wd = os.path.join(a.export, "weights")
    os.makedirs(a.out, exist_ok=True)

    w = {L: read_mem(os.path.join(wd, f"{L}_w.mem"), 1, True).reshape(M, C, 3, 3) for L, (C, M, _) in LAYERS.items()}
    thr = {L: read_mem(os.path.join(wd, f"{L}_thr.mem"), 8, True).reshape(-1, 15) for L in list(LAYERS) + ["fc1"]}
    dr = {L: read_mem(os.path.join(wd, f"{L}_dir.mem"), 1, False) for L in list(LAYERS) + ["fc1"]}
    wf1 = read_mem(os.path.join(wd, "fc1_w.mem"), 1, True).reshape(64, 1024)
    wf2 = read_mem(os.path.join(wd, "fc2_w.mem"), 1, True).reshape(10, 64)
    bias = read_mem(os.path.join(wd, "fc2_bias.mem"), 8, True)

    # bounds that make the narrow accumulators and clamped thresholds exact
    maxw = max(int(np.abs(x).max()) for x in list(w.values()) + [wf1, wf2])
    assert maxw <= 7, maxw
    assert 27 * 7 * 255 < (1 << 16) and 1024 * 7 * 15 < (1 << (TW - 1))

    # weight banks
    banks = np.zeros((16, DEPTH), dtype=np.int64)
    for L, (C, M, MPER) in LAYERS.items():
        for k in range(M // MPER):
            for j in range(MPER):
                for c in range(C):
                    for r in range(3):
                        for s in range(3):
                            banks[k, OFF[L] + (j * C + c) * 9 + r * 3 + s] = w[L][k * MPER + j, c, r, s]
    for k in range(16):
        with open(os.path.join(a.out, f"wb{k}.mem"), "w") as fh:
            fh.write("\n".join(hexw(v, 4) for v in banks[k]) + "\n")

    # threshold banks
    def word(L, m):
        t = np.clip(thr[L][m], LO, HI)
        v = 0
        for i in range(15):
            v |= (int(t[i]) & ((1 << TW) - 1)) << (i * TW)
        return v | (int(dr[L][m] & 1) << 300)

    n_clamped = sum(int(((thr[L] < LO) | (thr[L] > HI)).sum()) for L in thr)
    for g in range(4):
        words = [0] * 48
        for j in range(16):
            words[0 * 16 + j] = word("conv1", j)
        for kr in range(2):
            for j in range(8):
                words[1 * 16 + kr * 8 + j] = word("conv2", (kr * 2 + (g >> 1)) * 8 + j)
        for kr in range(4):
            for j in range(4):
                words[2 * 16 + kr * 4 + j] = word("conv3", (kr * 4 + g) * 4 + j)
        with open(os.path.join(a.out, f"thr{g}.mem"), "w") as fh:
            fh.write("\n".join(format(v, "076x") for v in words) + "\n")

    with open(os.path.join(a.out, "fc1_w.mem"), "w") as fh:
        for c in range(1024):
            v = 0
            for m in range(64):
                v |= (int(wf1[m, c]) & 15) << (m * 4)
            fh.write(format(v, "064x") + "\n")
    with open(os.path.join(a.out, "fc2_w.mem"), "w") as fh:
        for c in range(64):
            v = 0
            for m in range(10):
                v |= (int(wf2[m, c]) & 15) << (m * 4)
            fh.write(format(v, "010x") + "\n")
    with open(os.path.join(a.out, "fc1_thr.mem"), "w") as fh:
        fh.write("\n".join(hexw(v, TW) for v in np.clip(thr["fc1"], LO, HI).ravel()) + "\n")
    with open(os.path.join(a.out, "fc1_dir.mem"), "w") as fh:
        fh.write("\n".join(hexw(v, 1) for v in dr["fc1"]) + "\n")
    for L in LAYERS:
        with open(os.path.join(a.out, f"{L}_dir.mem"), "w") as fh:
            fh.write("\n".join(hexw(v & 1, 1) for v in dr[L]) + "\n")
    with open(os.path.join(a.out, "fc2_bias.mem"), "w") as fh:
        fh.write("\n".join(hexw(v, 32) for v in bias) + "\n")
    print(f"packed into {a.out}: 16 weight banks x {DEPTH}, 4 threshold banks x 48, FC memories; "
          f"{n_clamped} thresholds clamped to {TW} bits")


if __name__ == "__main__":
    main()
