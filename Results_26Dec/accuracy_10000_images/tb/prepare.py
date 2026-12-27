"""Writes vec/inputs.bin (N x 3072 bytes, planes R,G,B) and vec/expected.txt (label pred logit0..9) for the CIFAR-10 test set.
Also checks the reference model against the 16 golden images, for both designs."""
import os, sys, numpy as np
W = "/work"; sys.path.insert(0, W + "/handoff/phase2")
from int_ref import IntRef, read_mem
ref = IntRef(W + "/handoff/phase2/export")
gd = W + "/windows/phase2/export/golden"; imgs = sorted(d for d in os.listdir(gd) if d.startswith("img"))
gx = np.stack([read_mem(f"{gd}/{d}/input.mem", 2, False).reshape(3, 32, 32) for d in imgs])
gl = np.stack([read_mem(f"{gd}/{d}/fc2_logits.mem", 8, True) for d in imgs])
g = ref.forward(gx, keep=False)["fc2_logits"]; z = np.load(W + "/finn/models/golden_io.npz")
print("reference on 16 golden images: logits equal", np.array_equal(g, gl), "| FINN golden: images equal", np.array_equal(z["x"].astype(int), gx), "logits equal", np.array_equal(z["logits"].astype(int).reshape(16, 10), gl))
raw = np.fromfile(W + "/accuracy_10k/data/cifar-10-batches-bin/test_batch.bin", np.uint8).reshape(-1, 3073)
y, x = raw[:, 0].astype(int), raw[:, 1:]
gold_in_set = [int(np.where((x == q.reshape(1, -1)).all(1))[0][0]) if (x == q.reshape(1, -1)).all(1).any() else -1 for q in gx]
print("test images", len(x), "per class", np.bincount(y).tolist(), "| golden images found at", gold_in_set)
out = "/out/vec"; os.makedirs(out, exist_ok=True); x.tofile(out + "/inputs.bin"); ok = 0
with open(out + "/expected.txt", "w") as f:
    for i in range(0, len(x), 500):
        st = ref.forward(x[i:i+500].reshape(-1, 3, 32, 32).astype(np.int64), keep=False)
        for lab, p, lg in zip(y[i:i+500], st["pred"], st["fc2_logits"]):
            f.write(f"{lab} {p} " + " ".join(str(int(v)) for v in lg) + "\n"); ok += int(lab == p)
print(f"reference model top-1 {ok}/{len(x)}")
