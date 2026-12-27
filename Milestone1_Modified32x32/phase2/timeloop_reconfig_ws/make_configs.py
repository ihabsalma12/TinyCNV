"""Weight-stationary alternatives for the 32x32 (1,024-PE) design, for the spec's Step 2.1 comparison.

    python3 make_configs.py && bash run_all.sh && python3 analyse.py

Each config starts from the OS config of the design (../timeloop_reconfig/configs/<layer>.yaml): same DRAM, GLB,
RF size (32 words), word size, energies and mapper settings. Only the dataflow changes: the RF keeps Weights
(Inputs and Outputs bypass it), input channels C and output channels M are spread over the PEs, and partial sums
are reduced across C before going back to the GLB.
  conv2_WS_1x32x32   one 32x32 array: C=16 x M=32           =   512 PEs busy (all channels are already spread)
  conv2_WS_2x        two copies, each on half of the columns = 1,024 PEs busy (the WS counterpart of sub-arrays)
  conv3_WS_1x32x32   one 32x32 array: C=32 x M=32           = 1,024 PEs busy
repro_*              the design's own OS configs, unchanged: they must give the saved results again.
"""
import copy, os, shutil, yaml
H = os.path.dirname(os.path.abspath(__file__)); SRC = os.environ.get("SRC", os.path.join(H, "..", "timeloop_reconfig", "configs"))
os.makedirs(os.path.join(H, "configs"), exist_ok=True)
def dump(d, n): yaml.safe_dump(d, open(os.path.join(H, "configs", n + ".yaml"), "w"), sort_keys=False)
def ws(layer, name, nsub, sub_factors):
    d = yaml.safe_load(open(os.path.join(SRC, layer + ".yaml")))
    chip = d["architecture"]["subtree"][0]["subtree"][0]
    old = [c for c in chip["local"] if c["name"].startswith("SUB")][0]
    old_name, new_name = old["name"], (f"SUB[0..{nsub-1}]" if nsub > 1 else "SUB[0..0]")
    old["name"] = new_name; old["attributes"]["meshX"] = nsub
    for c in chip["subtree"][0]["local"]: c["attributes"]["meshX"] = 32 * nsub
    for t in d["ERT"]["tables"]:
        if t["name"].endswith(old_name): t["name"] = t["name"].replace(old_name, new_name)
    if nsub == 1:                                        # Timeloop needs a real fan-out at SUB, so drop the level
        chip["local"].remove(old)
        d["ERT"]["tables"] = [t for t in d["ERT"]["tables"] if not t["name"].endswith(new_name)]
    f = dict(C=1, M=1, R=1, S=1, N=1, P=1, Q=1)
    s = lambda **k: " ".join(f"{a}={b}" for a, b in {**f, **k}.items())
    d["mapspace_constraints"]["targets"] = [
        dict(target="GLB", type="spatial", factors=s(Q=nsub), permutation="QMCRSNP", split=7),
        dict(target="SUB", type="spatial", factors=s(**sub_factors), permutation="MCRSNPQ", split=1),
        dict(target="SUB", type="datatype", keep=[], bypass=["Weights", "Inputs", "Outputs"]),
        dict(target="SUB", type="temporal", factors=s()),
        dict(target="RF", type="datatype", keep=["Weights"], bypass=["Inputs", "Outputs"]),
        dict(target="GLB", type="datatype", keep=["Weights", "Inputs", "Outputs"], bypass=[])]
    if nsub == 1:
        d["mapspace_constraints"]["targets"] = [
            dict(target="GLB", type="spatial", factors=s(**sub_factors), permutation="MCRSNPQ", split=1),
            *d["mapspace_constraints"]["targets"][4:]]
    dump(d, name)
ws("conv2", "conv2_WS_1x32x32", 1, dict(M=32, C=16))
ws("conv2", "conv2_WS_2x", 2, dict(M=32, C=16))
ws("conv3", "conv3_WS_1x32x32", 1, dict(M=32, C=32))
for l in ("conv2", "conv3"): shutil.copy(os.path.join(SRC, l + ".yaml"), os.path.join(H, "configs", f"repro_{l}_OS.yaml"))
