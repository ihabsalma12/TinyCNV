"""OS (as designed) against WS on the same 1,024 PEs: results.md and results.json, from out/*/timeloop-mapper.stats.txt."""
import json, os, re, sys
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H, "..", "timeloop"))
from summarize import parse
R = {n: parse(os.path.join(H, "out", n, "timeloop-mapper.stats.txt")) for n in
     ("repro_conv2_OS", "conv2_WS_1x32x32", "conv2_WS_2x", "repro_conv3_OS", "conv3_WS_1x32x32")}
SAVED = json.load(open(os.path.join(H, "..", "timeloop_reconfig", "results.json")))
def num(o, key):                      # first value stored under key anywhere in o
    if isinstance(o, dict):
        if key in o: return o[key]
        for v in o.values():
            r = num(v, key)
            if r is not None: return r
md = ["# OS and WS on 1,024 PEs, Conv2 and Conv3 (Timeloop v3.0.3)", "",
      "| Layer | Dataflow | PEs busy | Cycles | pJ/MAC | DRAM | GLB | RF | Energy (uJ) | GLB partial-sum accesses | GLB partial-sum words per cycle |",
      "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
lab = {"repro_conv2_OS": ("Conv2", "**OS, 4 x 16x16 (built)**"), "conv2_WS_1x32x32": ("Conv2", "WS, 1 x 32x32"), "conv2_WS_2x": ("Conv2", "WS, 2 copies"),
       "repro_conv3_OS": ("Conv3", "**OS, 16 x 8x8 (built)**"), "conv3_WS_1x32x32": ("Conv3", "WS, 1 x 32x32")}
out = {}
for n, r in R.items():
    f = {k: v / 1e3 for k, v in r["fJ_per_mac"].items()}; e = f["Total"] * r["macs"] / 1e6
    ps = r["levels"]["GLB"]["Outputs"]["accesses"]; busy = r["macs"] / r["cycles"]
    md.append(f"| {lab[n][0]} | {lab[n][1]} | {busy:,.0f} | {r['cycles']:,} | {f['Total']:.2f} | {f['DRAM']:.2f} | {f['GLB']:.2f} | {f['RF']:.2f} | {e:.3f} | {ps:,} | {ps/r['cycles']:.1f} |")
    out[n] = dict(cycles=r["cycles"], pes_busy=busy, energy_uJ=e, pJ_per_mac=f, glb_psum_accesses=ps, glb=r["levels"]["GLB"], rf=r["levels"]["RF"])
json.dump(out, open(os.path.join(H, "results.json"), "w"), indent=1)
open(os.path.join(H, "results.md"), "w").write("\n".join(md) + "\n"); print("\n".join(md))
for n, v in out.items(): print(n, {l: {d: v[l][d]["accesses"] for d in v[l]} for l in ("glb", "rf")})
