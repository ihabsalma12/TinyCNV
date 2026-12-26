"""Collect the Timeloop mapper results into one table (results.md + results.json).

Everything printed comes from out/<run>/timeloop-mapper.stats.txt and .map.txt.
The only derived column is 'on-chip kbit': GLB + RF accesses weighted by the W4A4 widths
(weights 4 bit, inputs 4 bit, psums 32 bit), because Timeloop counts words of one size.
"""
import glob
import json
import os
import re

BITS = {"Weights": 4, "Inputs": 4, "Outputs": 32}


def parse(path):
    txt = open(path).read()
    r = {}
    r["cycles"] = int(re.search(r"^Cycles: (\d+)", txt, re.M).group(1))
    r["energy_uJ"] = float(re.search(r"^Energy: ([\d.]+) uJ", txt, re.M).group(1))
    r["utilization"] = float(re.search(r"^Utilization: ([\d.]+)", txt, re.M).group(1))
    r["macs"] = int(re.search(r"Computes \(total\)\s*: (\d+)", txt).group(1))
    fj = {}
    block = txt.split("fJ/Compute")[-1]
    for name, v in re.findall(r"^\s+(\S[^=\n]*?)\s+= ([\d.]+)", block, re.M):
        fj[name.strip()] = float(v)
    r["fJ_per_mac"] = fj
    levels = {}
    for lvl in ("RF", "GLB", "DRAM"):
        sec = re.search(rf"=== {lvl} ===(.*?)(?:\n=== |\nLevel \d|\Z)", txt, re.S).group(1)
        stats = sec.split("STATS")[-1]
        per = {}
        for ds in ("Weights", "Inputs", "Outputs"):
            m = re.search(rf"\n    {ds}:\n(.*?)(?=\n    [A-Z][a-z]+:\n|\Z)", stats, re.S)
            if not m:
                continue
            body = m.group(1)

            def g(key):
                mm = re.search(rf"{re.escape(key)}\s*: ([\d.]+)", body)
                return float(mm.group(1)) if mm else 0.0
            inst = g("Utilized instances (max)")
            acc = (g("Scalar reads (per-instance)") + g("Scalar fills (per-instance)")
                   + g("Scalar updates (per-instance)")) * inst
            per[ds] = dict(accesses=int(acc), energy_pJ=g("Energy (total)"),
                           utilized_capacity=int(g("Utilized capacity")), instances=int(inst))
        levels[lvl] = per
    r["levels"] = levels
    r["onchip_kbit_w4a4"] = sum(levels[l][d]["accesses"] * BITS[d] for l in ("RF", "GLB")
                                for d in levels[l]) / 1e3
    return r


def loopnest(path):
    lines = [l.rstrip() for l in open(path) if l.strip().startswith(("|", "DRAM", "GLB", "RF"))]
    return "\n".join(lines)


def main():
    root = os.path.dirname(os.path.abspath(__file__))
    res = {}
    for d in sorted(glob.glob(os.path.join(root, "out", "*"))):
        st = os.path.join(d, "timeloop-mapper.stats.txt")
        if os.path.exists(st):
            name = os.path.basename(d)
            res[name] = parse(st)
            res[name]["mapping"] = loopnest(os.path.join(d, "timeloop-mapper.map.txt"))
    json.dump(res, open(os.path.join(root, "results.json"), "w"), indent=1)
    rows = ["| Run | Cycles | Util. | Energy (µJ) | pJ/MAC | DRAM pJ/MAC | GLB pJ/MAC | RF pJ/MAC | GLB accesses | RF accesses | On-chip kbit (W4A4) |",
            "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for n, r in res.items():
        f = r["fJ_per_mac"]
        gl = sum(v["accesses"] for v in r["levels"]["GLB"].values())
        rf = sum(v["accesses"] for v in r["levels"]["RF"].values())
        rows.append(f"| {n} | {r['cycles']:,} | {r['utilization']:.2f} | {r['energy_uJ']:.2f} | "
                    f"{f.get('Total', 0)/1e3:.2f} | {f.get('DRAM', 0)/1e3:.2f} | {f.get('GLB', 0)/1e3:.2f} | "
                    f"{f.get('RF', 0)/1e3:.2f} | {gl:,} | {rf:,} | {r['onchip_kbit_w4a4']:,.0f} |")
    md = ["# Timeloop Step 2.1 results (timeloop-mapper, EDP objective)", "", *rows, ""]
    for n, r in res.items():
        md += [f"## {n}", "", "```", r["mapping"], "```", ""]
    open(os.path.join(root, "results.md"), "w").write("\n".join(md))
    print("\n".join(rows))


if __name__ == "__main__":
    main()
