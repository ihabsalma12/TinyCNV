"""Writes the three folding files. PE = outputs computed in parallel, SIMD = inputs taken in parallel per output.

Cycles per image of a layer: MVAU = positions * (MH/PE) * (MW/SIMD); sliding window = positions * 9 * (channels/SIMD)
(or about one cycle per position with parallel_window); thresholds and pooling = positions * channels / PE.
"""
import json
import os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "folding")


def cfg(pad, swg, mvau, thr, pool, ram="auto"):
    d = {"Defaults": {}}
    for i, s in enumerate(pad):
        d[f"FMPadding_rtl_{i}"] = {"SIMD": s}
    for i, (s, par) in enumerate(swg):
        d[f"ConvolutionInputGenerator_rtl_{i}"] = {"SIMD": s, "parallel_window": par, "ram_style": "auto"}
    for i, (pe, simd) in enumerate(mvau):
        d[f"MVAU_rtl_{i}"] = {"PE": pe, "SIMD": simd, "ram_style": ram, "mem_mode": "internal_decoupled", "resType": "dsp"}
    for i, pe in enumerate(thr):
        d[f"Thresholding_rtl_{i}"] = {"PE": pe}
    for i, pe in enumerate(pool):
        d[f"Pool_hls_{i}"] = {"PE": pe}
    d["ElementwiseAdd_hls_0"] = {"PE": 1, "ram_style": "distributed"}
    return d


options = {
    # about one image every 3,072 cycles: matches the custom RTL (3,315 cycles) at the same clock
    "match": cfg([3, 16, 8], [(3, 1), (16, 0), (8, 0)], [(16, 9), (8, 48), (16, 24), (4, 8), (1, 1)], [8, 4, 2, 1], [8, 4, 2]),
    # half the speed
    "half": cfg([3, 8, 4], [(3, 1), (8, 0), (4, 0)], [(8, 9), (8, 24), (8, 24), (2, 8), (1, 1)], [4, 2, 1, 1], [4, 2, 1]),
    # a quarter of the speed
    "quarter": cfg([3, 4, 2], [(3, 0), (4, 0), (2, 0)], [(4, 9), (4, 24), (4, 24), (1, 8), (1, 1)], [2, 1, 1, 1], [2, 1, 1]),
}
os.makedirs(OUT, exist_ok=True)
for name, d in options.items():
    json.dump(d, open(os.path.join(OUT, f"{name}.json"), "w", newline="\n"), indent=2)
    print(name, "MVAU multipliers:", sum(v["PE"] * v["SIMD"] for k, v in d.items() if k.startswith("MVAU")))
