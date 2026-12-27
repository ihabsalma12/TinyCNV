"""Step 5a: write build/<option>/sim: simulation copy of the RTL, stand-ins for the HLS blocks, test vectors."""
import json
import os
import shutil
import sys

import numpy as np

opt = sys.argv[1]
OUT = os.environ.get("FINN_OUT", "/work/finn")
src, sim = (os.path.join(OUT, "build", opt, d) for d in ("src", "sim"))
shutil.rmtree(sim, ignore_errors=True)
os.makedirs(os.path.join(sim, "rtl"))
d = json.load(open(os.path.join(src, "design.json")))
for f in sorted(os.listdir(os.path.join(src, "rtl"))):
    s = open(os.path.join(src, "rtl", f), encoding="utf-8").read().replace("@MEMDIR@", "/work/finn/build/%s/src/mem" % opt)
    if f.startswith("MVAU_rtl") and f.endswith("_wrapper.v") and "memstream" not in f:
        # DSP48E2 cells are AMD library cells: use FINN's own behavioural model of the multipliers.
        # Only this switch is set; the FIFOs keep their real depth (FINN_SIMULATION would replace them).
        assert "`ifdef FINN_SIMULATION" in s
        s = s.replace("`ifdef FINN_SIMULATION", "`ifndef FINN_USE_DSP_CELLS")
    if f == "add_multi.sv":
        # Verilator does not allow a constant function inside a generate block: move it, unchanged, to module level.
        a, b = s.index("\t\ttypedef int unsigned  leaf_load_t"), s.index("\t\tlocalparam leaf_load_t   LEAF_LOAD")
        func, s = s[a:b], s[:a] + s[b:]
        k = s.index("\tuwire [SUM_WIDTH-1:0]  sum0;")
        s = s[:k] + func + s[k:]
    open(os.path.join(sim, "rtl", f), "w", encoding="utf-8", newline="\n").write(s)
for f in ("hls_standins.sv", "hls_wrappers.sv"):
    t = open(os.path.join(src, "standin", f), encoding="utf-8").read().replace("@MEMDIR@", "/work/finn/build/%s/src/standin" % opt)
    open(os.path.join(sim, "rtl", f), "w", encoding="utf-8", newline="\n").write(t)
z = np.load(os.path.join(OUT, "models", "golden_io.npz"))
x = z["x"].transpose(0, 2, 3, 1).reshape(-1, 1024, 3).astype(int)            # row, column, channel
words = x[..., 0] | x[..., 1] << 8 | x[..., 2] << 16
with open(os.path.join(sim, "vectors.txt"), "w", newline="\n") as f:
    f.write(f"{len(words)}\n")
    for w, y in zip(words, z["logits"]):
        f.write(" ".join(map(str, w)) + "\n" + " ".join(map(str, y)) + "\n")
print("sim folder ready:", opt)
