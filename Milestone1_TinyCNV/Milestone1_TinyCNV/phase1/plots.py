"""Paper figures for Phase 1: Roofline (5 layers) and Amdahl's Law.

    python plots.py --gpu T4                                   # analytical only
    python plots.py --gpu T4 --measured results/gpu_results.json

Writes results/roofline_<gpu>.png and results/amdahl_<gpu>.png at IEEE column width.
Measured points use achieved Ops/s = layer ops x batch / measured layer time, placed at the
layer's analytical OI (FP32 run on the FP32 roofline, W4A4-sim run on the FP32 roofline too,
because Brevitas fake-quant executes in FP32 on the GPU).
"""
import argparse
import json

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

COL_W = 3.5  # IEEE single column, inches
NAMES = ["conv1", "conv2", "conv3", "fc1", "fc2"]
MARK = dict(conv1="o", conv2="s", conv3="D", fc1="^", fc2="v")


def roofline_fig(wl, gpu, measured=None, out="results/roofline.png"):
    fig, ax = plt.subplots(figsize=(COL_W * 1.6, COL_W * 1.15))
    g = wl["gpus"][gpu]
    bw = g["dram_gbs"] * 1e9
    xs = [10 ** (i / 20) for i in range(-30, 81)]
    styles = {"FP32": ("tab:blue", "-"), "INT8": ("tab:orange", "--"), "W4A4": ("tab:green", ":")}
    for fmt, (c, ls) in styles.items():
        rf = wl["roofline"][f"{gpu}|{fmt}|1"]
        peak = rf["peak_ops"]
        ax.plot(xs, [min(peak, x * bw) / 1e12 for x in xs], color=c, ls=ls, lw=1.2,
                label=f"{fmt} roof ({rf['peak_label']}, {peak/1e12:.1f} T)")
        for b, fill in ((1, "full"), (64, "none")):
            rfb = wl["roofline"][f"{gpu}|{fmt}|{b}"]
            for p in rfb["points"]:
                ax.plot(p["oi"], p["attainable_ops"] / 1e12, MARK[p["name"]], color=c,
                        fillstyle=fill, ms=5)
    if measured:
        fp = next((r for r in measured["runs"] if r["model"] == "fp32" and r["batch"] == 1), None)
        lay = {r["name"]: r for r in wl["layers"]}
        oi = {p["name"]: p["oi_b1"] for p in wl["per_format"]["FP32"]["layers"]}
        for run in measured["runs"]:
            if run["model"] != "fp32":
                continue
            b = run["batch"]
            oib = {p["name"]: p["oi_b64"] for p in wl["per_format"]["FP32"]["layers"]} if b == 64 else oi
            for n in NAMES:
                t = run["layer_ms_per_batch"][n] / 1e3
                ach = lay[n]["ops"] * b / t
                ax.plot(oib[n], ach / 1e12, MARK[n], color="crimson", ms=5,
                        fillstyle="full" if b == 1 else "none")
        ax.plot([], [], "o", color="crimson", label="measured FP32 (filled B=1, hollow B=64)")
    ax.axvline(wl["roofline"][f"{gpu}|FP32|1"]["ridge_oi"], color="grey", lw=0.6, ls="-.")
    ax.set_xscale("log"); ax.set_yscale("log")
    ax.set_xlabel("Operational intensity (Ops/Byte)")
    ax.set_ylabel("Performance (TOPS)")
    ax.set_title(f"TinyCNV on {g['label']} (DRAM {g['dram_gbs']:.0f} GB/s)\n"
                 "filled = batch 1, hollow = batch 64; o c1  s c2  D c3  ^ fc1  v fc2", fontsize=8)
    ax.legend(fontsize=6, loc="lower right")
    ax.grid(True, which="both", lw=0.3, alpha=0.5)
    fig.tight_layout(); fig.savefig(out, dpi=300); plt.close(fig)
    print("wrote", out)


def amdahl_fig(wl, gpu, measured=None, out="results/amdahl.png"):
    fig, ax = plt.subplots(figsize=(COL_W * 1.6, COL_W))
    s = [1 + i * 0.25 for i in range(0, 397)]  # accelerator speedup 1..100x
    cases = []
    rf = wl["roofline"][f"{gpu}|FP32|1"]
    cases.append(("model FP32 B=1", rf["f_conv"], rf["f_convfc"], "tab:blue"))
    if measured:
        r = next((r for r in measured["runs"] if r["model"] == "fp32" and r["batch"] == 1), None)
        if r:
            cases.append(("measured FP32 B=1", r["f_conv"], r["f_convfc"], "crimson"))
    for label, fc, fcf, col in cases:
        ax.plot(s, [1 / ((1 - fc) + fc / k) for k in s], color=col, ls="-", lw=1.2,
                label=f"{label}: Conv2D only (f={fc*100:.0f}%, max {1/(1-fc):.2f}x)")
        ax.plot(s, [1 / ((1 - fcf) + fcf / k) for k in s], color=col, ls="--", lw=1.2,
                label=f"{label}: Conv2D+FC (f={fcf*100:.0f}%, max {1/(1-fcf):.2f}x)")
    ax.set_xscale("log")
    ax.set_xlabel("Speedup of the accelerated layers (x)")
    ax.set_ylabel("Whole-inference speedup (x)")
    ax.legend(fontsize=6)
    ax.grid(True, which="both", lw=0.3, alpha=0.5)
    fig.tight_layout(); fig.savefig(out, dpi=300); plt.close(fig)
    print("wrote", out)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--gpu", default="T4")
    ap.add_argument("--workload", default="results/workload.json")
    ap.add_argument("--measured", default=None)
    a = ap.parse_args()
    wl = json.load(open(a.workload))
    m = json.load(open(a.measured)) if a.measured else None
    roofline_fig(wl, a.gpu, m, f"results/roofline_{a.gpu}.png")
    amdahl_fig(wl, a.gpu, m, f"results/amdahl_{a.gpu}.png")
