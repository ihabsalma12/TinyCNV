"""python3 make_vectors_10k.py <phase2 dir> <test_batch> <out dir>: test images and the integer reference model's answers."""
import os, pickle, sys
import numpy as np
sys.path.insert(0, sys.argv[1])
from int_ref import IntRef
b = pickle.load(open(sys.argv[2], "rb"), encoding="bytes")
x = b[b"data"].reshape(-1, 3, 32, 32); y = b[b"labels"]; ref = IntRef(os.path.join(sys.argv[1], "export")); ok = 0
os.makedirs(sys.argv[3], exist_ok=True); x.astype(np.uint8).tofile(os.path.join(sys.argv[3], "inputs.bin"))
with open(os.path.join(sys.argv[3], "expected.txt"), "w") as f:
    for i in range(0, len(x), 500):
        st = ref.forward(x[i:i + 500], keep=False)
        for k, p in enumerate(st["pred"]):
            f.write(f"{y[i+k]} {int(p)} " + " ".join(str(int(v)) for v in st["fc2_logits"][k]) + "\n"); ok += int(p) == y[i + k]
print("images", len(x), "reference model correct", ok)
