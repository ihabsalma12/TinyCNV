"""GPU baseline benchmark for TinyCNV (CMP627 Phase 1).

Measures, on the full CIFAR-10 test set (10,000 images), for each model (FP32 and the
W4A4 Brevitas fake-quant "sim") and each batch size (1 and 64):
  * Top-1 accuracy
  * latency per image with CUDA events (torch.cuda.Event), end-to-end (host->device
    copy + forward + argmax) and compute-only (forward on data already on the GPU)
  * throughput (FPS)
  * average board power (W) from NVML, sampled in a background thread, plus idle power
  * energy per inference (mJ) = power x latency, and GOPS/W
  * per-layer time (conv1..fc2) with CUDA events in forward hooks -> Amdahl fractions
  * GPU boost clock, VRAM use, NVML utilisation

Output: results/gpu_results.json (load it into the Phase 1 page to overlay measured
points on the Roofline and fill the Amdahl and benchmark tables).

Usage (Colab / Kaggle / lab GPU):
    pip install brevitas nvidia-ml-py torchvision
    python train.py --quant fp32 --epochs 60                       # -> ckpt/fp32.pt
    python train.py --quant w4a4 --epochs 60 --init ckpt/fp32.pt   # -> ckpt/w4a4.pt
    python gpu_benchmark.py --fp32 ckpt/fp32.pt --w4a4 ckpt/w4a4.pt

Notes on rigour:
  * Data is preloaded into pinned host memory, so the data loader is never timed.
  * Warm-up runs first and is excluded: short passes, then full passes for >= 3 s, so cuDNN
    autotunes every batch shape (including the final partial batch) and clocks ramp up.
  * cudnn.benchmark = True; model in eval() under torch.inference_mode().
  * Power runs loop over the test set until at least --power-seconds have elapsed so NVML
    (which updates roughly every 20-100 ms) gets enough samples; at batch 1 a tiny model
    barely loads the GPU, so report both raw and idle-subtracted power.
  * nvidia-smi / NVML power is BOARD power (GPU + memory + VRMs + fan), unlike Vivado's
    chip-level estimate; say so in the paper.
"""
import argparse
import json
import os
import platform
import statistics
import threading
import time

import torch

from tinycnv import build_model

LAYER_NAMES = ["conv1", "conv2", "conv3", "fc1", "fc2"]
OPS_PER_IMAGE = 5_735_680  # 2 x 2,867,840 MACs, from workload.py


# ----------------------------------------------------------------------------- data
def load_cifar10_test(root, device_pin=True, synthetic=False):
    if synthetic:
        g = torch.Generator().manual_seed(0)
        x = torch.rand(10_000, 3, 32, 32, generator=g)
        y = torch.randint(0, 10, (10_000,), generator=g)
    else:
        import torchvision
        ds = torchvision.datasets.CIFAR10(root, train=False, download=True)
        x = torch.tensor(ds.data).permute(0, 3, 1, 2).float().div_(255.0)  # [0,1], no norm
        y = torch.tensor(ds.targets)
    if device_pin and torch.cuda.is_available():
        x, y = x.pin_memory(), y.pin_memory()
    return x, y


# ----------------------------------------------------------------------------- NVML
class PowerSampler:
    """Samples board power (W), SM clock (MHz) and utilisation (%) in a background thread."""

    def __init__(self, index=0, period_s=0.02):
        self.ok = False
        self.period = period_s
        try:
            import pynvml
            pynvml.nvmlInit()
            self.nv = pynvml
            self.h = pynvml.nvmlDeviceGetHandleByIndex(index)
            self.ok = True
        except Exception as e:  # no NVML (CPU test run or unsupported board)
            print(f"[power] NVML unavailable: {e}")
        self.samples, self.clocks, self.utils = [], [], []
        self._stop = threading.Event()

    def info(self):
        if not self.ok:
            return {}
        nv, h = self.nv, self.h
        d = {}
        for key, fn in [
            ("name", lambda: nv.nvmlDeviceGetName(h)),
            ("sm_max_clock_mhz", lambda: nv.nvmlDeviceGetMaxClockInfo(h, nv.NVML_CLOCK_SM)),
            ("mem_max_clock_mhz", lambda: nv.nvmlDeviceGetMaxClockInfo(h, nv.NVML_CLOCK_MEM)),
            ("power_limit_w", lambda: nv.nvmlDeviceGetEnforcedPowerLimit(h) / 1000),
            ("driver", lambda: nv.nvmlSystemGetDriverVersion()),
        ]:
            try:
                v = fn()
                d[key] = v.decode() if isinstance(v, bytes) else v
            except Exception:
                pass
        return d

    def energy_mj(self):
        """Cumulative board energy in mJ (Volta and newer), or None."""
        try:
            return float(self.nv.nvmlDeviceGetTotalEnergyConsumption(self.h))
        except Exception:
            return None

    def _run(self):
        nv, h = self.nv, self.h
        while not self._stop.is_set():
            try:
                self.samples.append(nv.nvmlDeviceGetPowerUsage(h) / 1000.0)
                self.clocks.append(nv.nvmlDeviceGetClockInfo(h, nv.NVML_CLOCK_SM))
                self.utils.append(nv.nvmlDeviceGetUtilizationRates(h).gpu)
            except Exception:
                pass
            time.sleep(self.period)

    def __enter__(self):
        self.samples, self.clocks, self.utils = [], [], []
        self._stop.clear()
        if self.ok:
            self.t = threading.Thread(target=self._run, daemon=True)
            self.t.start()
        return self

    def __exit__(self, *a):
        self._stop.set()
        if self.ok:
            self.t.join()

    def summary(self):
        if not self.samples:
            return dict(power_w=None, sm_clock_mhz=None, util_pct=None, n_samples=0)
        return dict(power_w=statistics.fmean(self.samples),
                    sm_clock_mhz=statistics.fmean(self.clocks) if self.clocks else None,
                    util_pct=statistics.fmean(self.utils) if self.utils else None,
                    n_samples=len(self.samples))


# ----------------------------------------------------------------------------- timing
class Timer:
    """CUDA-event timer on GPU, perf_counter fallback on CPU (for dry runs)."""

    def __init__(self, cuda):
        self.cuda = cuda

    def event(self):
        if self.cuda:
            e = torch.cuda.Event(enable_timing=True)
            e.record()
            return e
        return time.perf_counter()

    def ms(self, a, b):
        if self.cuda:
            return a.elapsed_time(b)
        return (b - a) * 1e3

    def sync(self):
        if self.cuda:
            torch.cuda.synchronize()


@torch.inference_mode()
def accuracy(model, x, y, dev, bs=500):
    correct = 0
    for i in range(0, len(x), bs):
        xb = x[i:i + bs].to(dev, non_blocking=True)
        correct += (model(xb).argmax(1).cpu() == y[i:i + bs]).sum().item()
    return 100.0 * correct / len(x)


@torch.inference_mode()
def run_pass(model, x, dev, bs, timer, end_to_end=True, x_dev=None):
    """One pass over all images. Returns per-batch latencies (ms) and total time (ms)."""
    lat = []
    start = timer.event()
    for i in range(0, len(x), bs):
        if end_to_end:
            e0 = timer.event()
            xb = x[i:i + bs].to(dev, non_blocking=True)
            pred = model(xb).argmax(1)
            e1 = timer.event()
        else:
            xb = x_dev[i:i + bs]
            e0 = timer.event()
            pred = model(xb)
            e1 = timer.event()
        lat.append((e0, e1, xb.shape[0]))
    stop = timer.event()
    timer.sync()
    per_batch = [(timer.ms(a, b), n) for a, b, n in lat]
    return per_batch, timer.ms(start, stop)


@torch.inference_mode()
def per_layer_times(model, x, dev, bs, timer, n_images=1000):
    """Average per-layer time (ms per batch) via CUDA events in pre/post forward hooks."""
    marks, handles = {}, []

    def pre(name):
        def f(m, inp):
            marks.setdefault(name, []).append([timer.event(), None])
        return f

    def post(name):
        def f(m, inp, out):
            marks[name][-1][1] = timer.event()
        return f

    for name in LAYER_NAMES:
        mod = getattr(model, name)
        handles.append(mod.register_forward_pre_hook(pre(name)))
        handles.append(mod.register_forward_hook(post(name)))
    e2e = []
    for i in range(0, min(n_images, len(x)), bs):
        a = timer.event()
        model(x[i:i + bs].to(dev, non_blocking=True)).argmax(1)
        b = timer.event()
        e2e.append((a, b))
    timer.sync()
    for h in handles:
        h.remove()
    res = {n: statistics.fmean(timer.ms(a, b) for a, b in marks[n]) for n in LAYER_NAMES}
    total = statistics.fmean(timer.ms(a, b) for a, b in e2e)
    res_other = max(total - sum(res.values()), 0.0)
    return res, res_other, total


def benchmark(kind, ckpt, x, y, dev, args, sampler, timer):
    model = build_model(kind)
    if ckpt and os.path.exists(ckpt):
        model.load_state_dict(torch.load(ckpt, map_location="cpu"))
        print(f"[{kind}] loaded {ckpt}")
    else:
        print(f"[{kind}] WARNING: no checkpoint -> random weights (accuracy meaningless)")
    model = model.to(dev).eval()
    acc = accuracy(model, x, y, dev)
    print(f"[{kind}] top-1 accuracy {acc:.2f}%")
    x_dev = x.to(dev)
    runs = []
    for bs in args.batch_sizes:
        # warm-up: short passes, then full untimed passes for >= warmup_seconds. Full passes
        # include the final partial batch (10,000 % 64 = 16), so cuDNN autotunes that shape
        # here and not inside the timed pass, and they let the GPU clock ramp up from idle.
        for _ in range(args.warmup):
            run_pass(model, x[: bs * 4], dev, bs, timer)
        t_w = time.perf_counter()
        while True:
            run_pass(model, x, dev, bs, timer)
            if time.perf_counter() - t_w >= args.warmup_seconds:
                break
        if dev.type == "cuda":
            torch.cuda.reset_peak_memory_stats()
        # 1) end-to-end latency over the full test set
        pb, total_ms = run_pass(model, x, dev, bs, timer, end_to_end=True)
        lat_img = [ms / n for ms, n in pb]
        lat_batch = [ms for ms, n in pb if n == bs]
        # 2) compute-only (input already resident on GPU)
        pb_c, total_c = run_pass(model, x, dev, bs, timer, end_to_end=False, x_dev=x_dev)
        # 3) power: idle baseline, then loop passes for >= power_seconds
        with sampler:
            time.sleep(args.idle_seconds)
        idle = sampler.summary()
        e_start = sampler.energy_mj() if sampler.ok else None
        imgs, t0 = 0, time.perf_counter()
        with sampler:
            while time.perf_counter() - t0 < args.power_seconds:
                run_pass(model, x, dev, bs, timer, end_to_end=True)
                imgs += len(x)
        wall = time.perf_counter() - t0
        e_end = sampler.energy_mj() if sampler.ok else None
        load = sampler.summary()
        # 4) per-layer breakdown
        layer_ms, other_ms, e2e_ms = per_layer_times(model, x, dev, bs, timer)

        lat_ms = statistics.fmean(lat_img)
        fps = len(x) / (total_ms / 1e3)
        p = load["power_w"]
        energy_mj = p * (1e3 / fps) if p else None   # P x (time per image), batch-amortised
        r = dict(
            model=kind, batch=bs, accuracy=acc,
            latency_ms_per_img=lat_ms,
            latency_ms_per_img_p50=statistics.median(lat_img),
            latency_ms_per_img_p99=sorted(lat_img)[int(0.99 * (len(lat_img) - 1))],
            latency_ms_per_batch=statistics.fmean(lat_batch) if lat_batch else None,
            compute_only_ms_per_img=statistics.fmean(ms / n for ms, n in pb_c),
            fps=fps, fps_compute_only=len(x) / (total_c / 1e3),
            power_w_avg=p, power_w_idle=idle["power_w"],
            power_w_dynamic=(p - idle["power_w"]) if p and idle["power_w"] else None,
            power_samples=load["n_samples"], sm_clock_mhz_avg=load["sm_clock_mhz"],
            util_pct_avg=load["util_pct"],
            energy_mj_per_img=energy_mj,
            energy_mj_per_img_nvml_counter=((e_end - e_start) / imgs) if e_start and e_end else None,
            gops_per_w=(OPS_PER_IMAGE / 1e9) / (energy_mj / 1e3) if energy_mj else None,
            achieved_gops=OPS_PER_IMAGE * fps / 1e9,
            vram_peak_mb=torch.cuda.max_memory_allocated() / 2**20 if dev.type == "cuda" else None,
            layer_ms_per_batch=layer_ms, other_ms_per_batch=other_ms, e2e_ms_per_batch_hooked=e2e_ms,
            power_wall_s=wall,
        )
        conv = sum(layer_ms[n] for n in ("conv1", "conv2", "conv3"))
        fc = layer_ms["fc1"] + layer_ms["fc2"]
        r["f_conv"] = conv / e2e_ms
        r["f_convfc"] = (conv + fc) / e2e_ms
        r["amdahl_conv"] = 1 / (1 - r["f_conv"]) if r["f_conv"] < 1 else None
        r["amdahl_convfc"] = 1 / (1 - r["f_convfc"]) if r["f_convfc"] < 1 else None
        runs.append(r)
        pw = f"{p:.1f} W" if p else "n/a"
        print(f"[{kind} bs={bs}] {lat_ms:.4f} ms/img, {fps:,.0f} FPS, power {pw}, "
              f"f_conv {r['f_conv']*100:.1f}%, f_conv+fc {r['f_convfc']*100:.1f}%")
    return runs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--fp32", default="ckpt/fp32.pt")
    ap.add_argument("--w4a4", default="ckpt/w4a4.pt")
    ap.add_argument("--models", nargs="+", default=["fp32", "w4a4"])
    ap.add_argument("--batch-sizes", nargs="+", type=int, default=[1, 64])
    ap.add_argument("--data", default="./data")
    ap.add_argument("--warmup", type=int, default=20)
    ap.add_argument("--warmup-seconds", type=float, default=3.0,
                    help="full untimed passes before timing (autotune every batch shape, ramp clocks)")
    ap.add_argument("--power-seconds", type=float, default=15.0)
    ap.add_argument("--idle-seconds", type=float, default=3.0)
    ap.add_argument("--synthetic", action="store_true", help="random data (dry run, no download)")
    ap.add_argument("--limit", type=int, default=None, help="use only N test images (dry run)")
    ap.add_argument("--out", default="results/gpu_results.json")
    args = ap.parse_args()

    cuda = torch.cuda.is_available()
    dev = torch.device("cuda" if cuda else "cpu")
    if not cuda:
        print("WARNING: no CUDA device - running a CPU dry run (numbers are NOT the GPU baseline)")
    torch.backends.cudnn.benchmark = True
    x, y = load_cifar10_test(args.data, synthetic=args.synthetic)
    if args.limit:
        x, y = x[: args.limit], y[: args.limit]
    sampler, timer = PowerSampler(), Timer(cuda)

    out = dict(
        gpu=dict(device=torch.cuda.get_device_name(0) if cuda else platform.processor() or "cpu",
                 torch=torch.__version__, cuda=torch.version.cuda, **sampler.info()),
        settings=vars(args), dataset_images=len(x), ops_per_image=OPS_PER_IMAGE, runs=[],
    )
    ckpts = dict(fp32=args.fp32, w4a4=args.w4a4)
    for kind in args.models:
        out["runs"] += benchmark(kind, ckpts[kind], x, y, dev, args, sampler, timer)
    os.makedirs(os.path.dirname(args.out) or ".", exist_ok=True)
    with open(args.out, "w") as fh:
        json.dump(out, fh, indent=1)
    print(f"\nwrote {args.out} - load it into the Phase 1 page (Measured results section)")


if __name__ == "__main__":
    main()
