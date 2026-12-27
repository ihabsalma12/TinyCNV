"""Project RTL cycles for other array shapes from the RTL's own schedule (../../hw/rtl/tinycnv_top.sv),
assuming the same scheme is scaled unchanged (ROWS x COLS generics). Not simulated.

Per conv layer, per tile pair: 2 x (C*9 MAC + 1 flush + COLS drain) + ROWS*COLS/2 writes;
tile pairs = ceil(M/ROWS) * (H/2) * ceil(W/COLS).
Per FC layer, per tile: C MAC + 1 flush + ROWS write cycles; tiles = ceil(M/ROWS).
Plus 1 cycle per layer (S_NEXT). Check: 8x8 must give the measured per-layer sum 63,391.
"""
from math import ceil
CONV = [dict(C=3, M=16, H=32), dict(C=16, M=32, H=16), dict(C=32, M=64, H=8)]
FC = [dict(C=1024, M=64), dict(C=64, M=10)]


def project(rows, cols):
    parts = dict(mac=0, drain=0, write=0, fc_over=0, layer=0)
    for l in CONV:
        tp = ceil(l["M"] / rows) * (l["H"] // 2) * ceil(l["H"] / cols)
        parts["mac"] += tp * 2 * l["C"] * 9
        parts["drain"] += tp * 2 * (1 + cols)
        parts["write"] += tp * rows * cols // 2
        parts["layer"] += 1
    for l in FC:
        t = ceil(l["M"] / rows)
        parts["mac"] += t * l["C"]; parts["fc_over"] += t * (1 + rows); parts["layer"] += 1
    parts["total"] = sum(parts.values())
    return parts


if __name__ == "__main__":
    base = project(8, 8)["total"]
    print("8x8 check:", base, "(measured 63,391)")
    for r, c in [(4, 4), (8, 8), (16, 8), (8, 16), (16, 16)]:
        p = project(r, c)
        print(f"{r}x{c}", p, f"speed-up {base/p['total']:.2f}x", f"overhead share {(p['total']-p['mac'])/p['total']:.1%}")
