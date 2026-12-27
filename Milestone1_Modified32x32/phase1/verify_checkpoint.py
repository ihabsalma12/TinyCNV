"""Re-check both checkpoints on the full CIFAR-10 test set (CPU, same integer grid x/255 as training).
    python verify_checkpoint.py <phase1 dir> <ckpt dir> <cifar-10-batches-py/test_batch> [int_ref predictions .npy]
"""
import sys, pickle, numpy as np, torch
sys.path.insert(0, sys.argv[1]); from tinycnv import build_model
b = pickle.load(open(sys.argv[3], "rb"), encoding="bytes")
x = torch.from_numpy(b[b"data"].reshape(-1, 3, 32, 32)).float() / 255; y = np.array(b[b"labels"])
for k in ("fp32", "w4a4"):
    m = build_model(k); sd = torch.load(f"{sys.argv[2]}/{k}.pt", map_location="cpu", weights_only=True)
    r = m.load_state_dict(sd, strict=False); m.eval()
    print(k, "missing keys", list(r.missing_keys), "unexpected", list(r.unexpected_keys))
    with torch.no_grad(): p = torch.cat([m(x[i:i+500]).argmax(1) for i in range(0, len(x), 500)]).numpy()
    print(f"{k}: top-1 {100*(p==y).mean():.2f}% ({int((p==y).sum())}/{len(y)})")
    if k == "w4a4":
        print("per-class accuracy %", [round(100*float((p[y==c]==c).mean()),1) for c in range(10)])
        for n in ("conv1.0","conv2.0","conv3.0","fc1.1","fc2.0"):
            q = m.get_submodule(n).quant_weight(); w = torch.round(q.value/q.scale)
            print(f"  {n}: weight bits {int(q.bit_width)}, integer range [{int(w.min())}, {int(w.max())}], distinct levels {len(w.unique())}")
        if len(sys.argv) > 4: print("agreement with integer model:", (p == np.load(sys.argv[4])).sum(), "of", len(p))
