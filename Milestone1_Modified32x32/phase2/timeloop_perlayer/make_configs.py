"""Per-layer dataflow study (Phase 2, Step 2.1 extension).

All five TinyCNV layers x {WS, OS, RS, OSrtl} on the 8x8 array, so a dataflow can be chosen
per layer and compared on energy, cycles, EDP and hardware cost (analyse.py).

    python make_configs.py && bash run_all.sh && python analyse.py

Same architecture and energies as ../timeloop (Assignment #1 Part 4: DRAM 200, GLB 20,
RF 1.5 pJ/word, MAC 1.0 pJ; GLB 32,768 words; RF 16 words per PE; 32-bit words), imported
from ../timeloop/make_configs.py so the two studies cannot drift apart.

What changes from ../timeloop:
  * Layers: Conv1..FC2 (FC as 1x1 convolutions with P = Q = 1). Shapes from the RTL layer
    table (hw/rtl/tinycnv_layers.svh): C = 3,16,32,1024,64; M = 16,32,64,64,10;
    input H = W = 32,16,8 for the convs (stride 1, pad 1 -> P = Q = H).
  * Spatial factors are pinned per layer to the largest factor <= 8 that divides the layer
    dimension (Conv1 C = 3 -> 3, FC2 M = 10 -> 5), because the old fixed 8s do not divide every
    layer. A first attempt left them free; the random mapper then settled on worse maps
    (e.g. Conv3 OS on 32 PEs), so they are pinned, the search is 4x longer, and analyse.py
    checks that every run's DRAM traffic is at the compulsory minimum.
  * RS (row stationary, Eyeriss style) is added for the three conv layers.

Dataflows (what the constraints pin down; the mapper chooses all other factors):
  WS     array X = M, Y = C (pinned). RF keeps Weights; P, Q innermost. Psums reduced across Y.
  OS     array X = Q, Y = M. RF keeps Outputs; C, R, S innermost. No spatial reduction.
  OSrtl  OS with a 1-word RF (one psum per PE), the dataflow the RTL implements.
  RS     array Y = R (all 3 filter rows) x C (<= 2, so Y <= 8), X = P (8 output rows). RF keeps Weights,
         Inputs and Outputs; S then Q innermost, so each PE runs a 1-D row convolution and
         psums are reduced across the R rows of the array. Not defined for FC (R = S = P = Q = 1).
"""
import importlib.util
import os

import yaml

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("base", os.path.join(HERE, "..", "timeloop", "make_configs.py"))
base = importlib.util.module_from_spec(spec)
spec.loader.exec_module(base)

N = 8   # 8x8 array, the built design
LAYERS = {
    "conv1": dict(C=3, M=16, R=3, S=3, N=1, P=32, Q=32),
    "conv2": dict(C=16, M=32, R=3, S=3, N=1, P=16, Q=16),
    "conv3": dict(C=32, M=64, R=3, S=3, N=1, P=8, Q=8),
    "fc1": dict(C=1024, M=64, R=1, S=1, N=1, P=1, Q=1),
    "fc2": dict(C=64, M=10, R=1, S=1, N=1, P=1, Q=1),
}
DATAFLOWS = ("WS", "OS", "OSrtl", "RS")


def fit(dim, cap):
    """Largest divisor of dim that is <= cap: the biggest spatial factor that tiles dim exactly."""
    return max(d for d in range(1, cap + 1) if dim % d == 0)


def spatial_factors(df, i):
    """Spatial factors pinned per layer (X dims first). Pinning keeps the random mapper's search
    on the dataflow's natural full-array mapping; leaving them free made it settle on worse maps."""
    if df == "WS":                       # X = M, Y = C
        x = {"M": fit(i["M"], N)}; y = {"C": fit(i["C"], N)}
    elif df in ("OS", "OSrtl"):          # X = Q, Y = M
        x = {"Q": fit(i["Q"], N)}; y = {"M": fit(i["M"], N)}
    else:                                # RS: X = P (output rows), Y = R (all filter rows) x C
        x = {"P": fit(i["P"], N)}; y = {"R": i["R"], "C": fit(i["C"], N // i["R"])}
    f = {d: 1 for d in "CMRSNPQ"}
    f.update(x); f.update(y)
    order = list(x) + list(y) + [d for d in "CMRSNPQ" if d not in x and d not in y]
    return " ".join(f"{d}={f[d]}" for d in "CMRSNPQ"), "".join(order), len(x)


def constraints(df, inst):
    glb_keep = {"target": "GLB", "type": "datatype", "keep": ["Weights", "Inputs", "Outputs"], "bypass": []}
    factors, perm, split = spatial_factors(df, inst)
    sp = {"target": "GLB", "type": "spatial", "factors": factors, "permutation": perm, "split": split}
    if df == "WS":
        keep = {"target": "RF", "type": "datatype", "keep": ["Weights"], "bypass": ["Inputs", "Outputs"]}
        tm = {"target": "RF", "type": "temporal", "factors": "C=1 M=1", "permutation": "QPNSRCM"}
    elif df in ("OS", "OSrtl"):
        keep = {"target": "RF", "type": "datatype", "keep": ["Outputs"], "bypass": ["Weights", "Inputs"]}
        tm = {"target": "RF", "type": "temporal", "permutation": "SRCNPQM"}
        if df == "OSrtl":
            tm["factors"] = "M=1 P=1 Q=1 N=1"
    else:  # RS
        keep = {"target": "RF", "type": "datatype", "keep": ["Weights", "Inputs", "Outputs"], "bypass": []}
        tm = {"target": "RF", "type": "temporal", "factors": "R=1", "permutation": "SQCMNPR"}
    return {"mapspace_constraints": {"targets": [sp, keep, tm, glb_keep]}}


# Base mapper settings with a longer search (victory-condition 1500 -> 6000).
MAPPER = {"mapper": dict(base.MAPPER["mapper"], **{"victory-condition": 6000, "search-size": 60000,
                                                   "timeout": 60000})}


def main():
    cfg = os.path.join(HERE, "configs")
    os.makedirs(cfg, exist_ok=True)
    runs = []
    for lyr, inst in LAYERS.items():
        for df in DATAFLOWS:
            if df == "RS" and inst["R"] == 1:
                continue
            name = f"{lyr}_{df}"
            doc = {}
            doc.update(base.arch(N, base.RTL_RF_DEPTH if df == "OSrtl" else base.RF_DEPTH))
            doc.update(base.ert(N))
            doc.update({"problem": {"shape": base.SHAPE, "instance": inst}})
            doc.update(constraints(df, inst))
            doc.update(MAPPER)
            with open(os.path.join(cfg, f"{name}.yaml"), "w") as fh:
                yaml.safe_dump(doc, fh, sort_keys=False)
            runs.append(name)
    with open(os.path.join(HERE, "run_all.sh"), "w") as fh:
        fh.write("#!/usr/bin/env bash\n# Runs timeloop-mapper on every configuration; outputs in out/<name>/\n"
                 "set -e\ncd \"$(dirname \"$0\")\"\n")
        for r in runs:
            fh.write(f"mkdir -p out/{r} && (cd out/{r} && timeloop-mapper ../../configs/{r}.yaml > mapper.log 2>&1)"
                     f" && echo done {r}\n")
    print(f"wrote {len(runs)} configs and run_all.sh")


if __name__ == "__main__":
    main()
