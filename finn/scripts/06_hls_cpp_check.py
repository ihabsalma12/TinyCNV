"""Step 6: compile FINN's generated HLS C++ (pooling, bias adder) with g++ and run it on the golden layer data.

This checks the function of FINN's own C++. It is not FINN's cppsim (that needs the Vitis headers) and it says
nothing about timing or about the Verilog that Vitis HLS will produce. Usage: 06_hls_cpp_check.py <option> ...
"""
import concurrent.futures as cf
import json
import os
import subprocess
import sys

import numpy as np

from common import OUT, golden, golden_images

AP = "/tmp/finn_build/ap_types"
if not os.path.isdir(AP):       # AMD's open-source ap_int headers (Apache 2.0)
    subprocess.check_call(["git", "clone", "-q", "--depth", "1", "https://github.com/Xilinx/HLS_arbitrary_Precision_Types", AP])
print("ap_int headers:", subprocess.check_output(["git", "-C", AP, "rev-parse", "HEAD"], text=True).strip())
imgs = golden_images()
CH, SZ = [16, 32, 64], [32, 16, 8]


def run(job):
    opt, name = job
    src = os.path.join(OUT, "build", opt, "src")
    d = json.load(open(os.path.join(src, "design.json")))
    if name.startswith("Pool"):
        i, pe = int(name[-1]), d["pool"][name][2]
        c, s = CH[i], SZ[i]
        x = np.stack([golden(g, f"conv{i+1}_act", 1, False, (c, s, s)) for g in imgs])
        y = np.stack([golden(g, f"conv{i+1}_pool", 1, False, (c, s // 2, s // 2)) for g in imgs])
        x, y = (v.transpose(0, 2, 3, 1).reshape(-1, pe) for v in (x, y))
        it = ot = "ap_uint<4>"
    else:
        pe = 1
        y = np.stack([golden(g, "fc2_logits", 8, True, (10,)) for g in imgs])
        x = y - np.array(d["bias"])
        x, y = x.reshape(-1, 1), y.reshape(-1, 1)
        it, ot = f"ap_int<{d['add_in_bits']}>", f"ap_int<{d['out_type'][3:]}>"
    w = f"/tmp/chk_{opt}_{name}"
    with open(w + ".txt", "w") as f:
        f.write(f"{len(x)} {len(y)}\n")
        np.savetxt(f, x, fmt="%d")
        np.savetxt(f, y, fmt="%d")
    top = os.path.join(src, "hls", name, f"top_{name}.cpp")
    subprocess.run(["g++", "-std=c++14", "-O1", "-w", f'-DTOP_FILE="{top}"', f"-DTOP={name}", f"-DIN_T={it}", f"-DOUT_T={ot}", f"-DPES={pe}",
                    f"-I{OUT}/sim/cpp", f"-I{AP}/include", f"-I{src}/hlslib/finn-hlslib", f"-I{src}/hlslib/custom_hls",
                    f"{OUT}/sim/cpp/check.cpp", "-o", w], check=True, capture_output=True, text=True)
    r = subprocess.run([w, w + ".txt"], capture_output=True, text=True)
    return f"{opt:8s} {name:22s} {r.stdout.strip()} {r.stderr[-300:]}", r.returncode


jobs = [(o, n) for o in sys.argv[1:] for n in ("Pool_hls_0", "Pool_hls_1", "Pool_hls_2", "ElementwiseAdd_hls_0")]
fail = 0
with cf.ThreadPoolExecutor(4) as ex:
    futs = [ex.submit(run, j) for j in jobs]
    for f, j in zip(futs, jobs):
        try:
            msg, rc = f.result()
        except subprocess.CalledProcessError as e:
            msg, rc = f"{j} COMPILE FAIL\n" + "\n".join(l for l in e.stderr.splitlines() if "error" in l)[:1500], 1
        print(msg)
        fail += rc != 0
sys.exit(fail != 0)
