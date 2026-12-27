"""Does the integer export come from this checkpoint? Compare every 4-bit weight in export/weights with the checkpoint.
    python verify_export.py <phase1 dir> <ckpt dir> <phase2 dir>"""
import sys, numpy as np, torch
sys.path[:0] = [sys.argv[1], sys.argv[3]]
from tinycnv import build_model
from int_ref import read_mem
m = build_model("w4a4"); m.load_state_dict(torch.load(sys.argv[2] + "/w4a4.pt", map_location="cpu", weights_only=True)); m.eval()
bad = tot = 0
for k, n in dict(conv1="conv1.0", conv2="conv2.0", conv3="conv3.0", fc1="fc1.1", fc2="fc2.0").items():
    q = m.get_submodule(n).quant_weight(); w = torch.round(q.value / q.scale).long().numpy().ravel()
    e = read_mem(f"{sys.argv[3]}/export/weights/{k}_w.mem", 1, True); d = int((w != e).sum()); bad += d; tot += len(e)
    print(f"{k}: {len(e)} weights, {d} differ")
print(f"TOTAL {tot} weights, {bad} differ -> {'PASS' if bad == 0 else 'FAIL'}")
