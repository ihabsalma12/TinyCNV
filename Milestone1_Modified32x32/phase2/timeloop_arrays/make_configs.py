"""Array-size sweep (Phase 2, Step 2.1 extension): how big, and what shape, should the PE array be?

    python make_configs.py && bash run_all.sh && python analyse.py

Arrays (rows x columns): 4x4, 8x8 (built), 16x8, 8x16, 16x16. Rows hold output channels (M),
columns hold output pixels along a row (Q), as in the RTL. Dataflows:
  * OS on all five layers (the dataflow the RTL implements);
  * WS on FC1 and FC2 (the FC mode recommended by ../timeloop_perlayer).
Everything else is shared with ../timeloop_perlayer (energies from Assignment #1 Part 4: DRAM 200,
GLB 20, RF 1.5 pJ/word, MAC 1.0 pJ; GLB 32,768 words; RF 16 words/PE; 32-bit words; spatial
factors pinned to the largest divisor that fits; longer search). Only the PE count and mesh change.

Not modelled (so bigger arrays look better here than in hardware): on-chip network wire energy
(reported as 0, as in every study here), broadcast fan-out on the clock, and the GLB bandwidth a
wider array needs (no bandwidth limits; cycles = MACs / PEs used).
"""
import copy
import importlib.util
import os

import yaml

HERE = os.path.dirname(os.path.abspath(__file__))


def _load(name, rel):
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, rel))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


base = _load("base", "../timeloop/make_configs.py")
pl = _load("pl", "../timeloop_perlayer/make_configs.py")

ARRAYS = {"4x4": (4, 4), "8x8": (8, 8), "16x8": (16, 8), "8x16": (8, 16), "16x16": (16, 16), "32x32": (32, 32)}  # rows x cols
RUNS = [(l, "OS") for l in pl.LAYERS] + [("fc1", "WS"), ("fc2", "WS")]


def arch(rows, cols):
    """../timeloop arch with a rows x cols mesh (X = columns)."""
    doc = copy.deepcopy(base.arch(8, base.RF_DEPTH))
    pe = doc["architecture"]["subtree"][0]["subtree"][0]["subtree"][0]
    pe["name"] = f"PE[0..{rows * cols - 1}]"
    for comp in pe["local"]:
        comp["attributes"]["meshX"] = cols
    return doc


def ert(rows, cols):
    doc = copy.deepcopy(base.ert(8))
    for t in doc["ERT"]["tables"]:
        t["name"] = t["name"].replace("PE[0..63]", f"PE[0..{rows * cols - 1}]")
    return doc


def fit(dim, cap):
    return max(d for d in range(1, cap + 1) if dim % d == 0)


def constraints(df, i, rows, cols):
    f = {d: 1 for d in "CMRSNPQ"}
    if df == "OS":     # X (columns) = Q, Y (rows) = M
        f["Q"], f["M"] = fit(i["Q"], cols), fit(i["M"], rows); perm = "QMCRSNP"
    else:              # WS: X (columns) = M, Y (rows) = C
        f["M"], f["C"] = fit(i["M"], cols), fit(i["C"], rows); perm = "MCRSNPQ"
    sp = {"target": "GLB", "type": "spatial", "factors": " ".join(f"{d}={f[d]}" for d in "CMRSNPQ"),
          "permutation": perm, "split": 1}
    doc = pl.constraints(df, i)
    doc["mapspace_constraints"]["targets"][0] = sp
    return doc


def main():
    cfg = os.path.join(HERE, "configs")
    os.makedirs(cfg, exist_ok=True)
    names = []
    for a, (r, c) in ARRAYS.items():
        for lyr, df in RUNS:
            inst = pl.LAYERS[lyr]
            name = f"{a}_{lyr}_{df}"
            doc = {}
            doc.update(arch(r, c)); doc.update(ert(r, c))
            doc.update({"problem": {"shape": base.SHAPE, "instance": inst}})
            doc.update(constraints(df, inst, r, c))
            doc.update(pl.MAPPER)
            with open(os.path.join(cfg, f"{name}.yaml"), "w") as fh:
                yaml.safe_dump(doc, fh, sort_keys=False)
            names.append(name)
    with open(os.path.join(HERE, "run_all.sh"), "w") as fh:
        fh.write("#!/usr/bin/env bash\n# Runs timeloop-mapper on every configuration; outputs in out/<name>/\n"
                 "set -e\ncd \"$(dirname \"$0\")\"\n")
        for n in names:
            fh.write(f"[ -f out/{n}/timeloop-mapper.stats.txt ] || (mkdir -p out/{n} && cd out/{n} && "
                     f"timeloop-mapper ../../configs/{n}.yaml > mapper.log 2>&1) && echo done {n}\n")
    print(f"wrote {len(names)} configs and run_all.sh")


if __name__ == "__main__":
    main()
