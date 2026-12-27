"""Per-layer cost-benefit analysis of the Timeloop runs in out/ (results.md, results.json).

Every number comes from out/<layer>_<df>/timeloop-mapper.stats.txt, read with the parser of
../timeloop/summarize.py. Derived quantities and how they are formed:
  EDP              energy (uJ) x cycles, as Timeloop's own EDP objective.
  network totals   sums over the five layers (layers run one after another on one array).
  hybrid           per layer, the dataflow with the lowest value of the chosen metric.
  RF bits          RF words used per PE (Timeloop 'Utilized capacity', all tensors) x 64 PEs
                   x 32-bit words: the storage the dataflow needs, a hardware-cost proxy.
"""
import glob
import importlib.util
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("summ", os.path.join(HERE, "..", "timeloop", "summarize.py"))
summ = importlib.util.module_from_spec(spec)
spec.loader.exec_module(summ)

LAYERS = ["conv1", "conv2", "conv3", "fc1", "fc2"]
SHAPES = {  # same as make_configs.py
    "conv1": dict(C=3, M=16, R=3, S=3, P=32, Q=32), "conv2": dict(C=16, M=32, R=3, S=3, P=16, Q=16),
    "conv3": dict(C=32, M=64, R=3, S=3, P=8, Q=8), "fc1": dict(C=1024, M=64, R=1, S=1, P=1, Q=1),
    "fc2": dict(C=64, M=10, R=1, S=1, P=1, Q=1)}
DRAM_PJ = 200.0


def compulsory_dram_pj_per_mac(l):
    """Each weight, padded input and output word crosses DRAM exactly once (GLB holds the rest)."""
    s = SHAPES[l]
    words = (s["C"] * s["M"] * s["R"] * s["S"] + s["C"] * (s["P"] + s["R"] - 1) * (s["Q"] + s["S"] - 1)
             + s["M"] * s["P"] * s["Q"])
    macs = s["C"] * s["M"] * s["R"] * s["S"] * s["P"] * s["Q"]
    return words * DRAM_PJ / macs
DFS = ["OSrtl", "OS", "WS", "RS"]
PES, WORD = 64, 32
# Datapaths each dataflow needs on the array (from its constraints in make_configs.py).
NEEDS = {
    "OSrtl": "row broadcast of weights, column broadcast of inputs, 1 psum register per PE (the built RTL)",
    "OS":    "as OSrtl, plus a multi-word psum RF per PE",
    "WS":    "weight RF per PE filled once, input broadcast along rows, psum reduction chain down each column",
    "RS":    "RF for weights + inputs + psums per PE, diagonal input multicast, psum chain up the filter-row (R) axis",
}


def load():
    res = {}
    for d in sorted(glob.glob(os.path.join(HERE, "out", "*"))):
        st = os.path.join(d, "timeloop-mapper.stats.txt")
        if not os.path.exists(st):
            continue
        name = os.path.basename(d)
        r = summ.parse(st)
        r["mapping"] = summ.loopnest(os.path.join(d, "timeloop-mapper.map.txt"))
        lyr, df = name.split("_", 1)
        r["layer"], r["df"] = lyr, df
        # Timeloop prints Energy rounded to 0.01 uJ (FC2 is 0.17 uJ), so use fJ/MAC x MACs instead
        r["energy_uJ"] = r["fJ_per_mac"]["Total"] * r["macs"] / 1e9
        r["edp"] = r["energy_uJ"] * r["cycles"]
        r["rf_words_per_pe"] = sum(v["utilized_capacity"] for v in r["levels"]["RF"].values())
        r["pes_used"] = round(r["utilization"] * PES)
        res[name] = r
    return res


def main():
    res = load()
    get = lambda l, d: res.get(f"{l}_{d}")
    out = {"runs": {k: {kk: vv for kk, vv in v.items() if kk != "mapping"} for k, v in res.items()}}
    # search-quality checks
    checks = []
    for k, r in res.items():
        want = compulsory_dram_pj_per_mac(r["layer"]); got = r["fJ_per_mac"].get("DRAM", 0) / 1e3
        checks.append((k, "DRAM at compulsory minimum", f"{got:.2f} vs {want:.2f} pJ/MAC", abs(got - want) <= 0.005 * want + 0.01))
    old = json.load(open(os.path.join(HERE, "..", "timeloop", "results.json")))
    for l in ("conv2", "conv3"):
        for d in ("WS", "OS"):
            a = res.get(f"{l}_{d}"); b = old.get(f"{l}_{d}_8x8")
            if a and b:
                checks.append((f"{l}_{d}", "matches ../timeloop 8x8 run",
                               f"{a['fJ_per_mac']['Total']/1e3:.2f} vs {b['fJ_per_mac']['Total']/1e3:.2f} pJ/MAC, "
                               f"{a['cycles']:,} vs {b['cycles']:,} cycles",
                               abs(a['fJ_per_mac']['Total'] - b['fJ_per_mac']['Total']) < 10 and a['cycles'] == b['cycles']))
    out["checks"] = [dict(run=c[0], check=c[1], values=c[2], ok=c[3]) for c in checks]
    md = ["# Per-layer dataflow study: WS, OS, OSrtl, RS on the 8x8 array (Timeloop, EDP objective)", "",
          "Energies: Assignment #1 Part 4 (DRAM 200, GLB 20, RF 1.5 pJ/word, MAC 1.0 pJ). "
          "RF 16 words/PE (OSrtl: 1). GLB 32,768 words. 32-bit words.", "",
          "## Per layer", "",
          "| Layer | Dataflow | PEs used | Cycles | Energy (µJ) | pJ/MAC | DRAM | GLB | RF | EDP (µJ·cycle) | RF words/PE | On-chip kbit (W4A4) |",
          "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for l in LAYERS:
        for d in DFS:
            r = get(l, d)
            if not r:
                continue
            f = r["fJ_per_mac"]
            md.append(f"| {l} | {d} | {r['pes_used']} | {r['cycles']:,} | {r['energy_uJ']:.3f} | {f.get('Total',0)/1e3:.2f} | "
                      f"{f.get('DRAM',0)/1e3:.2f} | {f.get('GLB',0)/1e3:.2f} | {f.get('RF',0)/1e3:.2f} | {r['edp']:,.0f} | "
                      f"{r['rf_words_per_pe']} | {r['onchip_kbit_w4a4']:,.0f} |")
    # best per layer
    md += ["", "## Best dataflow per layer", "",
           "| Layer | Lowest energy | Lowest cycles | Lowest EDP | EDP of OSrtl ÷ best |", "| --- | --- | --- | --- | ---: |"]
    picks = {}
    for l in LAYERS:
        rs = [get(l, d) for d in DFS if get(l, d)]
        be = min(rs, key=lambda r: r["energy_uJ"]); bc = min(rs, key=lambda r: (r["cycles"], r["energy_uJ"]))
        bd = min(rs, key=lambda r: r["edp"])
        picks[l] = dict(energy=be["df"], cycles=bc["df"], edp=bd["df"])
        md.append(f"| {l} | {be['df']} ({be['energy_uJ']:.2f} µJ) | {bc['df']} ({bc['cycles']:,}) | {bd['df']} | "
                  f"{get(l,'OSrtl')['edp']/bd['edp']:.2f}× |")
    out["picks"] = picks
    # network totals
    def tot(choice):
        rr = [get(l, choice[l]) for l in LAYERS]
        e = sum(r["energy_uJ"] for r in rr); c = sum(r["cycles"] for r in rr)
        return dict(energy_uJ=e, cycles=c, edp=e * c, choice=choice)
    plans = {}
    for d in ("OSrtl", "OS", "WS"):
        plans[f"all {d}"] = tot({l: d for l in LAYERS})
    plans["OS convs + WS FCs"] = tot({l: ("WS" if l.startswith("fc") else "OS") for l in LAYERS})
    plans["OSrtl convs + WS FCs"] = tot({l: ("WS" if l.startswith("fc") else "OSrtl") for l in LAYERS})
    for m in ("energy", "edp"):
        plans[f"hybrid (min {m} per layer)"] = tot({l: picks[l][m] for l in LAYERS})
    ref = plans["all OSrtl"]
    md += ["", "## Whole network (sum over the five layers)", "",
           "| Plan | Dataflow per layer (conv1, conv2, conv3, fc1, fc2) | Cycles | Energy (µJ) | EDP (µJ·cycle) | Cycles vs all-OSrtl | Energy vs all-OSrtl |",
           "| --- | --- | ---: | ---: | ---: | ---: | ---: |"]
    for k, p in plans.items():
        md.append(f"| {k} | {', '.join(p['choice'][l] for l in LAYERS)} | {p['cycles']:,} | {p['energy_uJ']:.2f} | "
                  f"{p['edp']:,.0f} | {p['cycles']/ref['cycles']:.3f} | {p['energy_uJ']/ref['energy_uJ']:.3f} |")
    out["plans"] = plans
    md += ["", "## Hardware each dataflow needs", "", "| Dataflow | Datapaths | RF storage used (max over layers) |", "| --- | --- | ---: |"]
    for d in DFS:
        w = max((get(l, d)["rf_words_per_pe"] for l in LAYERS if get(l, d)), default=0)
        md.append(f"| {d} | {NEEDS[d]} | {w} words/PE = {w*PES*WORD:,} bits |")
    md += ["", "## Search-quality checks", "", "| Run | Check | Values | OK |", "| --- | --- | --- | --- |"]
    md += [f"| {c[0]} | {c[1]} | {c[2]} | {'yes' if c[3] else '**NO**'} |" for c in checks]
    md += ["", "## Mappings", ""]
    for k, r in res.items():
        md += [f"### {k}", "", "```", r["mapping"], "```", ""]
    open(os.path.join(HERE, "results.md"), "w").write("\n".join(md))
    json.dump(out, open(os.path.join(HERE, "results.json"), "w"), indent=1)
    print("\n".join(md[:md.index("## Mappings")]))


if __name__ == "__main__":
    main()
