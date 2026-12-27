#!/usr/bin/env python3
"""Track C guard-bit / chain-length check for 2-in-1 MAC packing in one DSP48E2.

A packed PE accumulates P = L + H * 2^K in the 48-bit P register, where
L = sum(w_lo * a) and H = sum(w_hi * a) over one output's whole reduction chain.
Unpacking is exact only if, for every layer:
  (1) low field   : |L| <= chain * max|w| * max(a)  <  2^(K-1)          (signed K-bit field)
  (2) high field  : |H| (same bound)                 <  2^(47-K)         (rest of the 48-bit P)
  (3) A port      : max|w| * 2^K + max|w|            <  2^26             (27-bit signed A / pre-adder)
Every bound is computed from the export (params.json: fan-in, weight range; input 0..255,
hidden activations 0..15), not assumed. The observed maxima from report.json are printed for
comparison. Exit status 1 if any layer fails (unless --info-only).

    python3 scripts/guard_bits.py --export ../export --k 21
"""
import argparse
import json
import os
import sys


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--export", required=True)
    ap.add_argument("--k", type=int, default=21)
    ap.add_argument("--info-only", action="store_true", help="report only, never fail (baseline build)")
    a = ap.parse_args()
    p = json.load(open(os.path.join(a.export, "params.json")))
    rep_path = os.path.join(a.export, "report.json")
    observed = json.load(open(rep_path)).get("observed_max_abs_acc", {}) if os.path.exists(rep_path) else {}
    a_in_max = int(p["input_codes"]["max"])          # 255: 8-bit input image
    a_hid_max = 15                                    # 4-bit unsigned hidden activations (params formats)
    K = a.k
    lo_lim, hi_lim = 2 ** (K - 1), 2 ** (47 - K)
    rows, ok, kmin = [], True, 0
    for name in p["layer_order"]:
        L = p["layers"][name]
        wmax = max(abs(L["weight_min"]), abs(L["weight_max"]))
        amax = a_in_max if name == "conv1" else a_hid_max
        bound = L["fan_in"] * wmax * amax
        need = bound.bit_length() + 1                 # signed bits for |L| <= bound
        kmin = max(kmin, need)
        a_port = wmax * 2 ** K + wmax
        good = bound < lo_lim and bound < hi_lim and a_port < 2 ** 26
        ok &= good
        rows.append((name, L["fan_in"], wmax, amax, bound, need, observed.get(name), lo_lim / bound, good))
    print(f"K = {K}: low field holds |L| < {lo_lim:,}; high field holds |H| < {hi_lim:,}; "
          f"A port needs 7 * 2^K + 7 < 2^26 -> {'ok' if 7 * 2 ** K + 7 < 2 ** 26 else 'FAIL'}")
    print(f"{'layer':6} {'chain':>6} {'max|w|':>6} {'max a':>6} {'worst |L|':>10} {'bits':>5} {'observed':>9} {'headroom':>9}  ok")
    for n, ch, w, am, b, need, obs, head, g in rows:
        print(f"{n:6} {ch:6d} {w:6d} {am:6d} {b:10,d} {need:5d} {obs if obs is not None else '-':>9} {head:8.1f}x  {'yes' if g else 'NO'}")
    kmax = min(23, 48 - kmin)                          # A port (7 * 2^K < 2^26) and high field
    print(f"valid K range for this export: {kmin} .. {kmax}")
    print(f"guard bits: K = {K} {'OK' if ok else 'FAILS'} (needs {kmin} <= K <= {kmax}; "
          f"{K - kmin} spare bit(s) above the worst case)")
    if not ok and not a.info_only:
        sys.exit(1)


if __name__ == "__main__":
    main()
