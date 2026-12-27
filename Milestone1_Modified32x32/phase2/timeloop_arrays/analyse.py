"""Array-size sweep analysis (results.md, results.json). Every number comes from
out/<array>_<layer>_<df>/timeloop-mapper.stats.txt, read with ../timeloop/summarize.py's parser.

Derived quantities:
  energy       fJ/MAC x MACs (Timeloop prints uJ rounded to 0.01).
  network      sum over the five layers, which run one after another.
  utilisation  network MACs / (cycles x PEs).
  PE-cycles    PEs x cycles: a size-time cost proxy (bigger arrays cost area even when idle).
  DSPs         one DSP48E2 per MAC (baseline RTL) or one per two MACs (Track C packing),
               against the 2,520 of the ZU9EG (Xilinx DS891).
  banks        feature-map banks = columns, weight banks = rows (the RTL's banking scheme).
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
ARRAYS = {"4x4": (4, 4), "8x8": (8, 8), "16x8": (16, 8), "8x16": (8, 16), "16x16": (16, 16), "32x32": (32, 32)}
LAYERS = ["conv1", "conv2", "conv3", "fc1", "fc2"]
ZU9EG_DSP = 2520


def load():
    res = {}
    for d in sorted(glob.glob(os.path.join(HERE, "out", "*"))):
        st = os.path.join(d, "timeloop-mapper.stats.txt")
        if not os.path.exists(st):
            continue
        name = os.path.basename(d)
        r = summ.parse(st)
        r["mapping"] = summ.loopnest(os.path.join(d, "timeloop-mapper.map.txt"))
        r["array"], r["layer"], r["df"] = name.split("_")
        r["energy_uJ"] = r["fJ_per_mac"]["Total"] * r["macs"] / 1e9
        rows, cols = ARRAYS[r["array"]]
        r["pes"] = rows * cols
        r["pes_used"] = round(r["macs"] / r["cycles"])  # exact: every mapping here has no idle temporal steps
        res[name] = r
    return res


def main():
    res = load()
    g = lambda a, l, d: res.get(f"{a}_{l}_{d}")
    md = ["# Array-size sweep: OS on all layers, WS on the FC layers (Timeloop, EDP objective)", "",
          "Rows = output channels (M), columns = output pixels (Q). Energies: Assignment #1 Part 4. "
          "RF 16 words/PE, GLB 32,768 words, 32-bit words. Network wire energy, clock fan-out and GLB "
          "bandwidth are not modelled.", "", "## Per layer (OS)", "",
          "| Array | Layer | PEs used / PEs | Cycles | pJ/MAC | GLB pJ/MAC | Energy (µJ) |",
          "| --- | --- | ---: | ---: | ---: | ---: | ---: |"]
    for a in ARRAYS:
        for l in LAYERS:
            r = g(a, l, "OS")
            if r:
                md.append(f"| {a} | {l} | {r['pes_used']} / {r['pes']} | {r['cycles']:,} | "
                          f"{r['fJ_per_mac']['Total']/1e3:.2f} | {r['fJ_per_mac'].get('GLB',0)/1e3:.2f} | {r['energy_uJ']:.3f} |")
    md += ["", "## FC layers: OS vs WS", "", "| Array | Layer | OS cycles | WS cycles | OS pJ/MAC | WS pJ/MAC |",
           "| --- | --- | ---: | ---: | ---: | ---: |"]
    for a in ARRAYS:
        for l in ("fc1", "fc2"):
            o, w = g(a, l, "OS"), g(a, l, "WS")
            if o and w:
                md.append(f"| {a} | {l} | {o['cycles']:,} | {w['cycles']:,} | {o['fJ_per_mac']['Total']/1e3:.2f} | "
                          f"{w['fJ_per_mac']['Total']/1e3:.2f} |")
    # network
    plans = {"all OS": {l: "OS" for l in LAYERS},
             "OS convs + WS FCs": {l: ("WS" if l.startswith("fc") else "OS") for l in LAYERS}}
    net = {}
    macs_total = None
    for a, (rows, cols) in ARRAYS.items():
        for p, ch in plans.items():
            rr = [g(a, l, ch[l]) for l in LAYERS]
            if not all(rr):
                continue
            c = sum(r["cycles"] for r in rr); e = sum(r["energy_uJ"] for r in rr); m = sum(r["macs"] for r in rr)
            macs_total = m
            net[(a, p)] = dict(array=a, plan=p, pes=rows * cols, cycles=c, energy_uJ=e, edp=e * c,
                               util=m / (c * rows * cols), pe_cycles=rows * cols * c,
                               dsp_base=rows * cols, dsp_packed=rows * cols // 2, fm_banks=cols, w_banks=rows)
    ref = net.get(("8x8", "all OS"))
    md += ["", "## Whole network", "",
           "| Array | Plan | PEs | Cycles | Speed-up vs 8×8 OS | Utilisation | Energy (µJ) | Energy vs 8×8 OS | EDP vs 8×8 OS | PE-cycles vs 8×8 OS |",
           "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for k, n in net.items():
        md.append(f"| {n['array']} | {n['plan']} | {n['pes']} | {n['cycles']:,} | {ref['cycles']/n['cycles']:.2f}× | "
                  f"{100*n['util']:.1f}% | {n['energy_uJ']:.2f} | {n['energy_uJ']/ref['energy_uJ']:.3f} | "
                  f"{n['edp']/ref['edp']:.3f} | {n['pe_cycles']/ref['pe_cycles']:.2f} |")
    md += ["", "## Hardware the array needs (RTL banking scheme, ZU9EG has 2,520 DSPs)", "",
           "| Array | PEs | DSPs (1 MAC/DSP) | DSPs (Track C, 2 MACs/DSP) | Share of ZU9EG DSPs (Track C) | Feature-map banks | Weight banks |",
           "| --- | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for a, (rows, cols) in ARRAYS.items():
        pe = rows * cols
        md.append(f"| {a} | {pe} | {pe} | {pe//2} | {100*(pe//2)/ZU9EG_DSP:.1f}% | {cols} | {rows} |")
    # checks
    checks = []
    for k, r in res.items():
        want = pla.compulsory_dram_pj_per_mac(r["layer"]); got = r["fJ_per_mac"].get("DRAM", 0) / 1e3
        checks.append((k, "DRAM at compulsory minimum", f"{got:.2f} vs {want:.2f}", abs(got - want) <= 0.005 * want + 0.01))
    pl = json.load(open(os.path.join(HERE, "..", "timeloop_perlayer", "results.json")))["runs"]
    for l in LAYERS:
        for d in ("OS", "WS"):
            a, b = g("8x8", l, d), pl.get(f"{l}_{d}")
            if a and b:
                checks.append((f"8x8_{l}_{d}", "matches ../timeloop_perlayer", f"{a['cycles']:,} cycles",
                               a["cycles"] == b["cycles"] and abs(a["fJ_per_mac"]["Total"] - b["fJ_per_mac"]["Total"]) < 1))
    md += ["", "## Search-quality checks", "", "| Run | Check | Values | OK |", "| --- | --- | --- | --- |"]
    md += [f"| {c[0]} | {c[1]} | {c[2]} | {'yes' if c[3] else '**NO**'} |" for c in checks]
    md += ["", "## Mappings", ""]
    for k, r in res.items():
        md += [f"### {k}", "", "```", r["mapping"], "```", ""]
    open(os.path.join(HERE, "results.md"), "w").write("\n".join(md))
    json.dump({"runs": {k: {kk: vv for kk, vv in v.items() if kk != "mapping"} for k, v in res.items()},
               "network": [v for v in net.values()], "checks": [dict(run=c[0], check=c[1], values=c[2], ok=c[3]) for c in checks]},
              open(os.path.join(HERE, "results.json"), "w"), indent=1)
    print("\n".join(md[:md.index("## Mappings")]))


if __name__ == "__main__":
    main()
