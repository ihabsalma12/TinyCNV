"""Generate the Phase 2 Step 2.1 Timeloop study: {WS, OS} x {Conv2, Conv3} x {8x8, 4x4} PEs.

    python make_configs.py            # writes configs/ and run_all.sh
    bash run_all.sh                   # needs timeloop-mapper (Timeloop v3 legacy YAML, as in Assignment 1)
    python summarize.py               # results table -> results.md / results.json

Where every number comes from:
  * Energy per action: Assignment #1 Part 4 -- DRAM 200 pJ/word, GLB 20 pJ/word,
    RF 1.5 pJ/word, MAC 1.0 pJ/op. Supplied as an ERT, so Accelergy is not needed.
    Timeloop still adds its own built-in models for on-chip network wires and spatial
    psum adders; summarize.py reports those components separately.
  * Layer shapes: spec section 2.1 (stride 1, padding 1 -> P = Q = input H = W).
  * PE array: 8x8 and 4x4, the two sizes the spec names as examples.
  * GLB depth: 32,768 words, the smallest power of two that holds the larger Conv3
    working set (18,432 weights + 32x10x10 padded inputs + 64x8x8 outputs = 25,728 words),
    so no layer refetches from DRAM and DRAM traffic stays at the compulsory minimum.
  * RF depth: 16 words per PE, enough for one 3x3 filter (9 weights) in WS.
  * Words are counted, not bits: every level uses one word size, as in Assignment #1.
    W4A4 makes weights and inputs 4-bit but psums 32-bit, so summarize.py also reports
    accesses per tensor for bit-weighting.
  * No bandwidth limits are modelled, so cycles = MACs / (PEs actually used).

Dataflows (what the constraints pin down; the mapper chooses every other factor):
  WS  weight stationary: PE array spatially over M (X) x C (Y); each PE's RF keeps only
      Weights, and the P, Q loops run innermost, so a weight is reused across output pixels.
      Inputs and psums bypass the RF; psums are reduced across the C dimension of the array.
  OS  output stationary: PE array spatially over Q (X) x M (Y); each PE's RF keeps only
      Outputs, and the reduction loops C, R, S run innermost, so a psum never leaves the PE
      until it is complete. Weights and inputs bypass the RF.
  OSrtl  the dataflow the RTL (hw/rtl) actually implements: OS on 8x8 with a 1-word RF per PE
      (the PE's 32-bit accumulator), so each PE holds exactly one psum at a time. Same energies,
      same GLB; only RF depth differs from OS. Run for Conv2 and Conv3 on 8x8 only.
"""
import os

import yaml

LAYERS = {
    "conv2": dict(C=16, M=32, R=3, S=3, N=1, P=16, Q=16),
    "conv3": dict(C=32, M=64, R=3, S=3, N=1, P=8, Q=8),
}
ARRAYS = {"8x8": 8, "4x4": 4}
ENERGY_PJ = {"DRAM": 200.0, "GLB": 20.0, "RF": 1.5, "MAC": 1.0}  # Assignment #1, Part 4
GLB_DEPTH = 32768
RF_DEPTH = 16
WORD_BITS = 32

SHAPE = {
    "name": "CNN-Layer",
    "dimensions": ["C", "M", "R", "S", "N", "P", "Q"],
    "coefficients": [{"name": "Wstride", "default": 1}, {"name": "Hstride", "default": 1},
                     {"name": "Wdilation", "default": 1}, {"name": "Hdilation", "default": 1}],
    "data-spaces": [
        {"name": "Weights", "projection": [[["C"]], [["M"]], [["R"]], [["S"]]]},
        {"name": "Inputs", "projection": [[["N"]], [["C"]], [["R", "Wdilation"], ["P", "Wstride"]],
                                          [["S", "Hdilation"], ["Q", "Hstride"]]]},
        {"name": "Outputs", "projection": [[["N"]], [["M"]], [["P"]], [["Q"]]], "read-write": True},
    ],
}


RTL_RF_DEPTH = 1   # tinycnv RTL: one 32-bit accumulator per PE (hw/rtl/pe.sv)


def arch(n, rf_depth=RF_DEPTH):
    pes = n * n
    return {"architecture": {"version": 0.3, "subtree": [{
        "name": "system",
        "local": [{"name": "DRAM", "class": "DRAM",
                   "attributes": {"type": "LPDDR4", "width": WORD_BITS, "block-size": 1, "word-bits": WORD_BITS}}],
        "subtree": [{
            "name": "chip",
            "local": [{"name": "GLB", "class": "SRAM",
                       "attributes": {"depth": GLB_DEPTH, "width": WORD_BITS, "block-size": 1,
                                      "word-bits": WORD_BITS}}],
            "subtree": [{
                "name": f"PE[0..{pes - 1}]",
                "local": [
                    {"name": "RF", "class": "regfile",
                     "attributes": {"depth": rf_depth, "width": WORD_BITS, "block-size": 1,
                                    "word-bits": WORD_BITS, "meshX": n}},
                    {"name": "mac", "class": "intmac", "attributes": {"datawidth": WORD_BITS, "meshX": n}},
                ]}],
        }],
    }]}}


def ert(n):
    pes = n * n

    def store(name, e):
        return {"name": name, "actions": [{"name": "read", "arguments": None, "energy": e},
                                           {"name": "write", "arguments": None, "energy": e},
                                           {"name": "idle", "arguments": None, "energy": 0.0}]}
    return {"ERT": {"version": 0.3, "tables": [
        store("system.DRAM", ENERGY_PJ["DRAM"]),
        store("system.chip.GLB", ENERGY_PJ["GLB"]),
        store(f"system.chip.PE[0..{pes - 1}].RF", ENERGY_PJ["RF"]),
        {"name": f"system.chip.PE[0..{pes - 1}].mac",
         "actions": [{"name": "mac_random", "arguments": None, "energy": ENERGY_PJ["MAC"]},
                     {"name": "idle", "arguments": None, "energy": 0.0}]},
    ]}}


def constraints(df, n):
    one = "N=1"
    if df == "WS":
        spatial = {"target": "GLB", "type": "spatial", "factors": f"M={n} C={n} P=1 Q=1 R=1 S=1 {one}",
                   "permutation": "MCPQRSN", "split": 1}
        rf_keep = {"target": "RF", "type": "datatype", "keep": ["Weights"], "bypass": ["Inputs", "Outputs"]}
        rf_time = {"target": "RF", "type": "temporal", "factors": "C=1 M=1", "permutation": "QPNSRCM"}
    else:  # OS and OSrtl
        spatial = {"target": "GLB", "type": "spatial", "factors": f"Q={n} M={n} C=1 P=1 R=1 S=1 {one}",
                   "permutation": "QMCPRSN", "split": 1}
        rf_keep = {"target": "RF", "type": "datatype", "keep": ["Outputs"], "bypass": ["Weights", "Inputs"]}
        rf_time = {"target": "RF", "type": "temporal", "permutation": "SRCNPQM"}
        if df == "OSrtl":   # one psum per PE: no M, P, Q, N loop at the RF level
            rf_time["factors"] = "M=1 P=1 Q=1 N=1"
    glb_keep = {"target": "GLB", "type": "datatype", "keep": ["Weights", "Inputs", "Outputs"], "bypass": []}
    return {"mapspace_constraints": {"targets": [spatial, rf_keep, rf_time, glb_keep]}}


MAPPER = {"mapper": {"optimization-metrics": ["edp"], "live-status": False, "num-threads": 2,
                     "algorithm": "random-pruned", "search-size": 15000, "timeout": 15000,
                     "victory-condition": 1500, "max-permutations-per-if-visit": 16, "log-stats": False}}


def main():
    root = os.path.dirname(os.path.abspath(__file__))
    cfg = os.path.join(root, "configs")
    os.makedirs(cfg, exist_ok=True)
    runs = []
    plan = [(a, n, df) for a, n in ARRAYS.items() for df in ("WS", "OS")] + [("8x8", 8, "OSrtl")]
    for a, n, df in plan:
            for lyr, inst in LAYERS.items():
                name = f"{lyr}_{df}_{a}"
                doc = {}
                doc.update(arch(n, RTL_RF_DEPTH if df == "OSrtl" else RF_DEPTH))
                doc.update(ert(n))
                doc.update({"problem": {"shape": SHAPE, "instance": inst}})
                doc.update(constraints(df, n))
                doc.update(MAPPER)
                with open(os.path.join(cfg, f"{name}.yaml"), "w") as fh:
                    yaml.safe_dump(doc, fh, sort_keys=False)
                runs.append(name)
    with open(os.path.join(root, "run_all.sh"), "w") as fh:
        fh.write("#!/usr/bin/env bash\n# Runs timeloop-mapper on every configuration; outputs in out/<name>/\nset -e\n"
                 "cd \"$(dirname \"$0\")\"\n")
        for r in runs:
            fh.write(f"mkdir -p out/{r} && (cd out/{r} && timeloop-mapper ../../configs/{r}.yaml > mapper.log 2>&1)"
                     f" && echo done {r}\n")
    print(f"wrote {len(runs)} configs and run_all.sh")


if __name__ == "__main__":
    main()
