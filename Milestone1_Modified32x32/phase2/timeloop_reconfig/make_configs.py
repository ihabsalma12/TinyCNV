"""Reconfigurable 32x32 study: one 1,024-PE array used per layer as sub-arrays that each hold a
whole output feature map (pixel-stationary: each PE owns one output pixel).

    python make_configs.py && bash run_all.sh && python analyse.py

Per layer (all spatial factors pinned; everything temporal is left to the mapper):
  conv1  1 sub-array  of 32x32 pixels, output channels M = 16 in time
  conv2  4 sub-arrays of 16x16 pixels, M split 4 ways (8 channels each, in time)
  conv3 16 sub-arrays of  8x8  pixels, M split 16 ways (4 channels each, in time)
  fc1_64    FC1 on 64 PEs   (M = 32 x C = 2): the practical choice (weights 64 per cycle)
  fc1_1024  FC1 on 1,024 PEs (M = 32 x C = 32): needs 1,024 weights per cycle
  fc2_10    FC2 on 10 PEs   (M = 10)
  fc2_320   FC2 on 320 PEs  (M = 10 x C = 32)

Architecture: DRAM -> GLB -> SUB[0..NS-1] -> PE[0..1023] (RF + MAC).
  SUB is an empty level that only gives Timeloop a second spatial fan-out, so M can be split
  over sub-arrays while each sub-array spreads P x Q over its PEs. It keeps no data (bypass all)
  and costs 0 pJ. Timeloop lays the sub-arrays out in one row (X), so the logical mesh is
  (NS * H) x H rather than 32 x 32; the energy model has no wire term, so this does not change
  any number.
Energies from Assignment #1 Part 4 (as every study here): DRAM 200, GLB 20, RF 1.5 pJ/word,
MAC 1.0 pJ; GLB 32,768 words; 32-bit words.
RF keeps Outputs and Inputs and bypasses Weights (broadcast each cycle), as the design does.
(A first run left the RF free to keep any tensor; the mapper ran 50 minutes on Conv1 alone without
finishing, its best map already being this one at 16.15 pJ/MAC.)
Mapper: the original Step 2.1 search (victory condition 1,500, 15,000 mappings), not the 4x longer
search of ../timeloop_perlayer: with 1,024 PEs one mapping is slow to evaluate and the longer search
ran 30+ minutes on Conv1 without finishing. Even so, run_all.sh stops a search (SIGINT, after which
timeloop-mapper writes its best mapping) once it has found nothing better for 4 minutes. analyse.py checks every run's DRAM traffic is at the
compulsory minimum and that the convs use all 1,024 PEs.
Design parameter, chosen and stated: RF = 32 words per PE (the design needs up to 16 output
accumulators in Conv1 plus input and weight words; the other studies used 16).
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
PES, RF_DEPTH = 1024, 32

# name: (layer, NS sub-arrays, factors at GLB->SUB, factors at SUB->PE (X dims first), X dims at SUB->PE)
RUNS = {
    "conv1":    ("conv1", 1,  {},        {"Q": 32, "P": 32}, 1),
    "conv2":    ("conv2", 4,  {"M": 4},  {"Q": 16, "P": 16}, 1),
    "conv3":    ("conv3", 16, {"M": 16}, {"Q": 8,  "P": 8},  1),
    "fc1_64":   ("fc1",   1,  {},        {"M": 32, "C": 2},  1),
    "fc1_1024": ("fc1",   1,  {},        {"M": 32, "C": 32}, 1),
    "fc2_10":   ("fc2",   1,  {},        {"M": 10},          1),
    "fc2_320":  ("fc2",   1,  {},        {"M": 10, "C": 32}, 1),
}


def arch(ns, x_pe):
    doc = copy.deepcopy(base.arch(32, RF_DEPTH))
    chip = doc["architecture"]["subtree"][0]["subtree"][0]
    chip["local"].append({"name": f"SUB[0..{ns - 1}]", "class": "regfile",
                          "attributes": {"depth": 1, "width": base.WORD_BITS, "block-size": 1,
                                         "word-bits": base.WORD_BITS, "meshX": ns}})
    pe = chip["subtree"][0]
    pe["name"] = f"PE[0..{PES - 1}]"
    for comp in pe["local"]:
        comp["attributes"]["meshX"] = x_pe
    return doc


def ert(ns):
    doc = copy.deepcopy(base.ert(32))
    t = doc["ERT"]["tables"]
    t.append({"name": f"system.chip.SUB[0..{ns - 1}]",
              "actions": [{"name": a, "arguments": None, "energy": 0.0} for a in ("read", "write", "idle")]})
    return doc


def factors(f):
    full = {d: 1 for d in "CMRSNPQ"}
    full.update(f)
    return " ".join(f"{d}={full[d]}" for d in "CMRSNPQ")


def constraints(top, pe_f, x_dims, ns):
    order = list(pe_f) + [d for d in "CMRSNPQ" if d not in pe_f]
    glb_sp = [{"target": "GLB", "type": "spatial", "factors": factors(top),
               "permutation": "".join(list(top) + [d for d in "CMRSNPQ" if d not in top]), "split": 7}]
    if ns == 1:
        glb_sp = []    # one sub-array: no fan-out between GLB and SUB, so no spatial level there
    return {"mapspace_constraints": {"targets": glb_sp + [
        {"target": "SUB", "type": "spatial", "factors": factors(pe_f), "permutation": "".join(order),
         "split": x_dims},
        {"target": "SUB", "type": "datatype", "keep": [], "bypass": ["Weights", "Inputs", "Outputs"]},
        {"target": "SUB", "type": "temporal", "factors": "C=1 M=1 R=1 S=1 N=1 P=1 Q=1"},
        # the design: each PE keeps its accumulators and input pixels; weights are broadcast every cycle
        {"target": "RF", "type": "datatype", "keep": ["Outputs", "Inputs"], "bypass": ["Weights"]},
        {"target": "GLB", "type": "datatype", "keep": ["Weights", "Inputs", "Outputs"], "bypass": []},
    ]}}


def main():
    cfg = os.path.join(HERE, "configs")
    os.makedirs(cfg, exist_ok=True)
    for name, (lyr, ns, top, pe_f, xd) in RUNS.items():
        x_pe = ns * pe_f[next(iter(pe_f))] if ns > 1 else 32   # sub-arrays side by side in X
        assert ns * eval("*".join(str(v) for v in pe_f.values())) <= PES
        doc = {}
        doc.update(arch(ns, x_pe)); doc.update(ert(ns))
        doc.update({"problem": {"shape": base.SHAPE, "instance": pl.LAYERS[lyr]}})
        doc.update(constraints(top, pe_f, xd, ns))
        doc.update(base.MAPPER)   # original Step 2.1 search (victory 1,500): see the note in the docstring
        with open(os.path.join(cfg, f"{name}.yaml"), "w") as fh:
            yaml.safe_dump(doc, fh, sort_keys=False)
    with open(os.path.join(HERE, "run_all.sh"), "w") as fh:
        fh.write("#!/usr/bin/env bash\n# Runs timeloop-mapper on every configuration; outputs in out/<name>/\n"
                 "set -e\ncd \"$(dirname \"$0\")\"\n")
        fh.write("# Each search is stopped with SIGINT (the mapper then writes its best mapping) once its log,\n"
                 "# which only grows when the mapper finds a better mapping, has not changed for STALL seconds.\n"
                 "STALL=${STALL:-240}\n"
                 "run() {\n"
                 "  [ -f out/$1/timeloop-mapper.stats.txt ] && return\n"
                 "  mkdir -p out/$1 && cd out/$1\n"
                 "  timeloop-mapper ../../configs/$1.yaml > mapper.log 2>&1 & pid=$!\n"
                 "  while kill -0 $pid 2>/dev/null; do\n"
                 "    sleep 10\n"
                 "    age=$(( $(date +%s) - $(stat -c %Y mapper.log 2>/dev/null || stat -f %m mapper.log) ))\n"
                 "    if [ $age -gt $STALL ]; then kill -INT $pid; echo \"$1: no improvement for ${STALL}s, stopped\" >> mapper.log; fi\n"
                 "  done\n"
                 "  wait $pid || true\n"
                 "  cd ../..; echo done $1\n"
                 "}\n")
        for n in RUNS:
            fh.write(f"run {n}\n")
    print(f"wrote {len(RUNS)} configs and run_all.sh")


if __name__ == "__main__":
    main()
