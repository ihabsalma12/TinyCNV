"""Split the packed FC weights for FCK = 1, 2, 4 inputs per cycle (the fc*_k*_*.mem files rc_top.sv reads).

    python3 split_fc.py <mem dir>            write fc1_k<K>_<i>.mem and fc2_k<K>_<i>.mem
    python3 split_fc.py <mem dir> --check    only compare with the files that are there

Bank i of K holds the weight words of FC inputs i, i+K, i+2K, ...
"""
import os, sys
d = sys.argv[1]; check = "--check" in sys.argv; bad = 0
for l in ("fc1", "fc2"):
    w = open(os.path.join(d, f"{l}_w.mem")).read().split()
    for k in (1, 2, 4):
        for i in range(k):
            p = os.path.join(d, f"{l}_k{k}_{i}.mem"); want = w[i::k]
            if check:
                ok = open(p).read().split() == want; bad += not ok; print(os.path.basename(p), "OK" if ok else "DIFFERS")
            else: open(p, "w").write("\n".join(want) + "\n")
sys.exit(bad > 0)
