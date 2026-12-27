"""Reconfigurable 32x32 analysis (results.md, results.json). Numbers come from
out/<run>/timeloop-mapper.stats.txt (parser of ../timeloop/summarize.py) and, for the fixed arrays
it is compared with, from ../timeloop_arrays/results.json (same energies, GLB, word size; RF 16).
Derived: energy = fJ/MAC x MACs; network = sum over the five layers; utilisation = MACs / (cycles x 1,024).
"""
import glob
import importlib.util
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))


def _load(name, rel):
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, rel))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


summ = _load("summ", "../timeloop/summarize.py")
pla = _load("pla", "../timeloop_perlayer/analyse.py")
LAYER_OF = {"conv1": "conv1", "conv2": "conv2", "conv3": "conv3", "fc1_64": "fc1", "fc1_1024": "fc1",
            "fc2_10": "fc2", "fc2_320": "fc2"}
SUBS = {"conv1": "1 × 32×32", "conv2": "4 × 16×16", "conv3": "16 × 8×8", "fc1_64": "64 PEs", "fc1_1024": "1,024 PEs",
        "fc2_10": "10 PEs", "fc2_320": "320 PEs"}
PLANS = {"practical (FC1 on 64, FC2 on 10 PEs)": ["conv1", "conv2", "conv3", "fc1_64", "fc2_10"],
         "full (FC1 on 1,024, FC2 on 320 PEs)": ["conv1", "conv2", "conv3", "fc1_1024", "fc2_320"]}


def load():
    res = {}
    for d in sorted(glob.glob(os.path.join(HERE, "out", "*"))):
        st = os.path.join(d, "timeloop-mapper.stats.txt")
        if not os.path.exists(st):
            continue
        n = os.path.basename(d)
        r = summ.parse(st)
        r["mapping"] = summ.loopnest(os.path.join(d, "timeloop-mapper.map.txt"))
        r["energy_uJ"] = r["fJ_per_mac"]["Total"] * r["macs"] / 1e9
        r["pes_used"] = round(r["macs"] / r["cycles"])
        r["rf_words_per_pe"] = sum(v["utilized_capacity"] for v in r["levels"]["RF"].values())
        res[n] = r
    return res


def main():
    res = load()
    md = ["# Reconfigurable 32×32 (sub-arrays per layer, pixel-stationary): Timeloop results", "",
          "Energies: Assignment #1 Part 4. GLB 32,768 words, RF 32 words/PE (chosen), 32-bit words. "
          "Neighbour shifting of inputs is not modelled: inputs are multicast from the GLB.", "",
          "## Per layer", "",
          "| Run | Sub-arrays | PEs used | Cycles | pJ/MAC | DRAM | GLB | RF | Energy (µJ) | RF words used/PE |",
          "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for n in ["conv1", "conv2", "conv3", "fc1_64", "fc1_1024", "fc2_10", "fc2_320"]:
        r = res.get(n)
        if not r:
            continue
        f = r["fJ_per_mac"]
        md.append(f"| {n} | {SUBS[n]} | {r['pes_used']} | {r['cycles']:,} | {f['Total']/1e3:.2f} | {f.get('DRAM',0)/1e3:.2f} | "
                  f"{f.get('GLB',0)/1e3:.2f} | {f.get('RF',0)/1e3:.2f} | {r['energy_uJ']:.3f} | {r['rf_words_per_pe']} |")
    arr = json.load(open(os.path.join(HERE, "..", "timeloop_arrays", "results.json")))
    fixed = {(n["array"], n["plan"]): n for n in arr["network"]}
    ref = fixed[("8x8", "all OS")]
    rows = []
    for k in [("8x8", "all OS"), ("16x8", "all OS"), ("32x32", "all OS"), ("32x32", "OS convs + WS FCs")]:
        n = fixed[k]; rows.append((f"fixed {k[0]}, {k[1]}", n["pes"], n["cycles"], n["energy_uJ"]))
    out = {"runs": {k: {kk: vv for kk, vv in v.items() if kk != "mapping"} for k, v in res.items()}, "plans": {}}
    for p, runs in PLANS.items():
        if all(r in res for r in runs):
            c = sum(res[r]["cycles"] for r in runs); e = sum(res[r]["energy_uJ"] for r in runs)
            rows.append((f"reconfigurable 32×32, {p}", 1024, c, e)); out["plans"][p] = dict(cycles=c, energy_uJ=e)
    md += ["", "## Whole network vs fixed arrays (Timeloop, compute cycles only)", "",
           "| Design | PEs | Cycles | Speed-up vs 8×8 | Utilisation | Energy (µJ) | Energy vs 8×8 | EDP vs 8×8 |",
           "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for name, pes, c, e in rows:
        md.append(f"| {name} | {pes:,} | {c:,} | {ref['cycles']/c:.2f}× | {100*2867840/(c*pes):.1f}% | {e:.2f} | "
                  f"{e/ref['energy_uJ']:.3f} | {(e*c)/(ref['energy_uJ']*ref['cycles']):.3f} |")
    checks = []
    for k, r in res.items():
        want = pla.compulsory_dram_pj_per_mac(LAYER_OF[k]); got = r["fJ_per_mac"].get("DRAM", 0) / 1e3
        checks.append((k, "DRAM at compulsory minimum", f"{got:.2f} vs {want:.2f}", abs(got - want) <= 0.005 * want + 0.01))
    for k in ("conv1", "conv2", "conv3", "fc1_1024"):
        if k in res:
            checks.append((k, "all 1,024 PEs busy", f"{res[k]['pes_used']}", res[k]["pes_used"] == 1024))
    md += ["", "## Checks", "", "| Run | Check | Values | OK |", "| --- | --- | --- | --- |"]
    md += [f"| {c[0]} | {c[1]} | {c[2]} | {'yes' if c[3] else '**NO**'} |" for c in checks]
    md += ["", "## Mappings", ""]
    for k, r in res.items():
        md += [f"### {k}", "", "```", r["mapping"], "```", ""]
    out["checks"] = [dict(run=c[0], check=c[1], values=c[2], ok=c[3]) for c in checks]
    open(os.path.join(HERE, "results.md"), "w").write("\n".join(md))
    json.dump(out, open(os.path.join(HERE, "results.json"), "w"), indent=1)
    print("\n".join(md[:md.index("## Mappings")]))


if __name__ == "__main__":
    main()
