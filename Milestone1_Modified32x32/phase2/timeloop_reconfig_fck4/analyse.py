"""Reads out/*/timeloop-mapper.stats.txt; conv results come from ../timeloop_reconfig/results.json. Writes results.md and .json."""
import json, os, re
HERE = os.path.dirname(os.path.abspath(__file__)); OLD = json.load(open(os.path.join(HERE, "..", "timeloop_reconfig", "results.json")))
MACS = 2867840
def parse(n):
    s = open(os.path.join(HERE, "out", n, "timeloop-mapper.stats.txt")).read().split("Summary Stats")[1]
    f = {k: float(v) / 1e3 for k, v in re.findall(r"^\s+(\S+)\s+= ([\d.]+)$", s.split("fJ/Compute")[1], re.M)}
    c = int(re.search(r"Cycles: (\d+)", s)[1]); m = int(re.search(r"Computes = (\d+)", s)[1])
    return dict(cycles=c, macs=m, units=round(m / c), pj=f, energy_uJ=f["Total"] * m / 1e6)
new = {n: parse(n) for n in ("repro_fc1_64", "repro_fc2_10", "fc1_256", "fc2_40")}
old = {n: dict(cycles=r["cycles"], energy_uJ=r["energy_uJ"], pj={k: v / 1e3 for k, v in r["fJ_per_mac"].items()}) for n, r in OLD["runs"].items()}
checks = []
for a, b in (("repro_fc1_64", "fc1_64"), ("repro_fc2_10", "fc2_10")):
    checks.append((f"{a} equals the saved {b}", f"{new[a]['cycles']} vs {old[b]['cycles']} cycles, {new[a]['pj']['Total']:.3f} vs {old[b]['pj']['Total']:.3f} pJ/MAC",
                   new[a]["cycles"] == old[b]["cycles"] and abs(new[a]["pj"]["Total"] - old[b]["pj"]["Total"]) < 0.001))
for a, b in (("fc1_256", "fc1_64"), ("fc2_40", "fc2_10")):
    checks.append((f"{a}: DRAM energy at the compulsory minimum", f"{new[a]['pj']['DRAM']:.2f} vs {old[b]['pj']['DRAM']:.2f} pJ/MAC", abs(new[a]["pj"]["DRAM"] - old[b]["pj"]["DRAM"]) < 0.01))
checks += [("fc1_256 uses 256 units", str(new["fc1_256"]["units"]), new["fc1_256"]["units"] == 256), ("fc2_40 uses 40 units", str(new["fc2_40"]["units"]), new["fc2_40"]["units"] == 40)]
rtl = dict(conv1=595, conv2=1235, conv3=1195, fc1_256=259, fc2_40=29)
plan = {n: (old[n] if n in old else new[n]) for n in rtl}
cyc = sum(p["cycles"] for p in plan.values()); en = sum(p["energy_uJ"] for p in plan.values())
prev = OLD["plans"]["practical (FC1 on 64, FC2 on 10 PEs)"]; o88 = (52096, None)
md = ["# Modified 32x32 design in Timeloop (4 FC inputs per cycle)", "", "Conv layers: saved results of `../timeloop_reconfig` (hardware unchanged). FC layers: new runs.", "",
      "| Layer | MAC units | Timeloop cycles | RTL cycles | pJ/MAC | DRAM | GLB | RF | Energy (uJ) |", "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
for n, p in plan.items():
    u = 1024 if n.startswith("conv") else p["units"]; f = p["pj"]
    md.append(f"| {n} | {u:,} | {p['cycles']:,} | {rtl[n]:,} | {f['Total']:.2f} | {f['DRAM']:.2f} | {f['GLB']:.2f} | {f['RF']:.2f} | {p['energy_uJ']:.3f} |")
md += [f"| **Total** | | **{cyc:,}** | **{sum(rtl.values()):,}** | | | | | **{en:.2f}** |", "",
       "| Design | Timeloop cycles | Energy (uJ) | Speed-up vs fixed 8x8 (52,096) |", "| --- | ---: | ---: | ---: |",
       f"| 1 FC input per cycle | {prev['cycles']:,} | {prev['energy_uJ']:.2f} | {52096/prev['cycles']:.2f}x |", f"| **4 FC inputs per cycle** | **{cyc:,}** | **{en:.2f}** | **{52096/cyc:.2f}x** |", "",
       f"RTL overhead over Timeloop: {sum(rtl.values()) - cyc} cycles ({100*(sum(rtl.values())/cyc-1):.1f}%).", "", "| Check | Values | OK |", "| --- | --- | --- |"]
md += [f"| {a} | {b} | {'yes' if c else '**NO**'} |" for a, b, c in checks]
open(os.path.join(HERE, "results.md"), "w").write("\n".join(md) + "\n")
json.dump(dict(runs=new, network=dict(cycles=cyc, energy_uJ=en), checks=checks), open(os.path.join(HERE, "results.json"), "w"), indent=1)
print("\n".join(md)); assert all(c[2] for c in checks)
