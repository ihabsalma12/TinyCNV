"""FC layers of the MODIFIED 32x32 design in Timeloop: 4 inputs per cycle (RTL parameter FCK = 4).

    python3 make_configs.py && bash run_all.sh && python3 analyse.py

Each config is a copy of ../timeloop_reconfig/configs/{fc1_64,fc2_10}.yaml (same energies, GLB, RF, word size,
mapper settings) in which only the spatial factors and the logical mesh width change:
  fc1_256   FC1 on 256 MAC units: 64 outputs x 4 inputs, as rc_top.sv computes it
  fc2_40    FC2 on  40 MAC units: 10 outputs x 4 inputs
The mesh is 64 wide for fc1_256, so the 64 outputs fit in one direction; no energy depends on the mesh.
repro_fc1_64 and repro_fc2_10 are the unchanged originals: they must give the saved results again.
"""
import os
import yaml

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "timeloop_reconfig", "configs")
RUNS = {  # name: (source, spatial M, spatial C, meshX)
    "repro_fc1_64": ("fc1_64", None, None, None), "repro_fc2_10": ("fc2_10", None, None, None),
    "fc1_256": ("fc1_64", 64, 4, 64), "fc2_40": ("fc2_10", 10, 4, 32)}
os.makedirs(os.path.join(HERE, "configs"), exist_ok=True)
for name, (src, m, c, mesh) in RUNS.items():
    doc = yaml.safe_load(open(os.path.join(SRC, src + ".yaml")))
    if m:
        t = [t for t in doc["mapspace_constraints"]["targets"] if t["target"] == "SUB" and t["type"] == "spatial"]
        assert len(t) == 1
        t[0].update(factors=f"C={c} M={m} R=1 S=1 N=1 P=1 Q=1", permutation="MCRSNPQ", split=1)
        for comp in doc["architecture"]["subtree"][0]["subtree"][0]["subtree"][0]["local"]:
            comp["attributes"]["meshX"] = mesh
    yaml.safe_dump(doc, open(os.path.join(HERE, "configs", name + ".yaml"), "w"), sort_keys=False)
print("wrote", len(RUNS), "configs")
