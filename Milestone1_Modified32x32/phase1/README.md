# CMP627 TinyCNV — Phase 1: Workload Analysis, Roofline Modeling & GPU Baseline

| File | What it does |
| --- | --- |
| `tinycnv.py` | TinyCNV topology (spec §2.1): FP32 model and the Brevitas W4A4 QAT model (8-bit unsigned input, 4-bit weights/activations, 32-bit bias on logits, FINN-friendly) |
| `workload.py` | Analytical profiling: params, MACs/FLOPs, compulsory traffic, OI for FP32/INT8/W4A4 at batch 1 and 64, Roofline ceilings and time model for T4/L4/A100, Amdahl fractions → `results/workload.json` |
| `train.py` | FP32 training and W4A4 QAT (warm-started from FP32) on CIFAR-10 |
| `gpu_benchmark.py` | Full test set, BS=1 and BS=64: Top-1, CUDA-event latency (end-to-end and forward-only), FPS, NVML power (avg, idle, energy counter), energy/inference, GOPS/W, clocks, VRAM, per-layer times and Amdahl → `results/gpu_results.json` |
| `plots.py` | Paper figures at IEEE column width: `results/roofline_<gpu>.png`, `results/amdahl_<gpu>.png` (with measured overlay if given) |
| `page/index.html` | Interactive Phase 1 explainer (also published as an artifact); load `gpu_results.json` into it |

## Run

```bash
pip install brevitas nvidia-ml-py torchvision matplotlib
python workload.py
python train.py --quant fp32 --epochs 60
python train.py --quant w4a4 --epochs 60 --init ckpt/fp32.pt
python gpu_benchmark.py --fp32 ckpt/fp32.pt --w4a4 ckpt/w4a4.pt
python plots.py --gpu T4 --measured results/gpu_results.json
python gpu_benchmark.py --fp32 ckpt/fp32.pt --mode graph --models fp32   # CUDA Graphs -> results/gpu_results_graph.json
```

`--mode graph` replays the whole forward pass as one CUDA graph per batch (no per-kernel launch overhead). If batch-1 latency drops far below the eager 0.661 ms, that measures the launch overhead directly and gives the stronger GPU baseline. Per-layer times and Amdahl fractions come only from the eager run (hooks cannot run inside a graph).

`gpu_benchmark.py --synthetic --limit 640` does a dry run without downloading CIFAR-10 (on CPU if no GPU).

## Key analytical results (from workload.py)

| Layer | In → out | Weights | MACs | MAC % | FP32 OI (B=1) | INT8 OI (B=1) | W4A4 OI (B=1) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Conv1 | 3×32×32 → 16×16×16 | 432 | 442,368 | 15.4 | 28.98 | 114.48 | 161.92 |
| Conv2 | 16×16×16 → 32×8×8 | 4,608 | 1,179,648 | 41.1 | 54.53 | 214.33 | 418.91 |
| Conv3 | 32×8×8 → 64×4×4 | 18,432 | 1,179,648 | 41.1 | 27.27 | 107.16 | 209.45 |
| FC1 | 1024 → 64 | 65,536 | 65,536 | 2.3 | 0.49 | 1.95 | 3.88 |
| FC2 | 64 → 10 | 640 | 640 | 0.0 | 0.44 | 1.63 | 2.96 |
| Total | | 89,648 | 2,867,840 | 100 | 13.33 | 52.78 | 101.31 |

* Ops/image = 5,735,680 (2 × MACs). Parameters 90,010 (weights + BN scale/shift + FC2 bias). Aux ops (BN/ReLU/pool) 107,712 (1.9%).
* Compulsory bytes per image, batch 1: FP32 430,224; INT8 108,672; W4A4 56,616 (3.96× and 7.60× less than FP32). Model bytes: FP32 360,040; INT8 91,096; W4A4 46,272.
* T4 ridge points: FP32 25.3, INT8 406.25, INT4 812.5 ops/byte. At batch 1 on T4, FP32 convs are compute-bound, FC1/FC2 memory-bound; in INT8 and W4A4 every layer is memory-bound. Network rate = total ops ÷ sum of per-layer times: FP32 3,736 GFLOPS, INT8 16,890 GOPS, W4A4 32,419 GOPS.
* Amdahl (T4, FP32, B=1): Roofline time model incl. PCIe input copy: Conv2D 36.0% → 1.56×, Conv2D+FC 79.9% → 4.98×. Measured (gpu_results.json): Conv2D 52.6% → 2.11×, Conv2D+FC 76.3% → 4.22×. MAC share alone (97.7% → 43×) overstates the gain.

## Measured GPU baseline (Tesla T4, results/gpu_results.json, rerun 12 Dec 2026)

| Metric | FP32 B=1 | FP32 B=64 | W4A4-sim B=1 | W4A4-sim B=64 |
| --- | ---: | ---: | ---: | ---: |
| Top-1 (%) | 84.35 | 84.35 | 84.47 | 84.47 |
| Latency mean (ms/img) | 0.661 | 0.0139 | 11.99 | 0.197 |
| Latency p50 / p99 (ms/img) | 0.633 / 1.075 | 0.0120 / 0.0228 | 11.09 / 18.97 | 0.171 / 0.296 |
| Throughput (FPS) | 1,471 | 70,637 | 83.3 | 5,127 |
| Board power avg / idle (W) | 28.4 / 27.7 | 55.6 / 33.9 | 32.2 / 32.0 | 33.3 / 31.2 |
| Energy P × t (mJ/img) | 19.3 | 0.79 | 387.0 | 6.50 |
| Efficiency (GOPS/W) | 0.30 | 7.28 | 0.015 | 0.88 |
| SM clock avg (MHz; max 1,590) | 585 | 1,543 | 586 | 585 |

All four configurations come from one session with the full-pass warm-up (`--warmup-seconds 3`); the FP32 B=64 mean is below its p99, so the start-up transient of the earlier run is gone. Batching raises FP32 throughput 48.0× and cuts energy per image 24.5×.

## CUDA Graphs run (Tesla T4, results/gpu_results_graph.json, FP32)

| Metric | Eager B=1 | Graph B=1 | Eager B=64 | Graph B=64 |
| --- | ---: | ---: | ---: | ---: |
| Latency mean (ms/img) | 0.661 | 0.0731 | 0.0139 | 0.00588 |
| Throughput (FPS) | 1,471 | 13,244 | 70,637 | 169,285 |
| Board power avg (W) | 28.4 | 40.4 | 55.6 | 68.8 |
| Energy P × t (mJ/img) | 19.3 | 3.05 | 0.79 | 0.41 |
| Efficiency (GOPS/W) | 0.30 | 1.88 | 7.28 | 14.12 |
| SM clock avg (MHz) | 585 | 1,569 | 1,543 | 1,489 |

One graph launch per batch cuts batch-1 latency 9.04× (89% of the eager time was kernel-launch overhead) and energy 6.32×; batch 64 gains 2.37×. Accuracy is unchanged (84.35%). The graph numbers are the stronger GPU baseline for the three-way comparison.

## Definitions

* Compulsory traffic per fused layer (conv+BN+ReLU+pool): bytes(B) = weights + BN values + B × (input + output activations), assuming every intermediate activation goes through DRAM.
* BatchNorm: folded at inference into one scale and one shift per channel, 32 bits each (team convention, as in the Phase 1 workload document); FC2 keeps 10 biases.
* Formats: FP32 4 B everywhere; INT8 1 B weights/activations; W4A4 0.5 B weights and hidden activations, 1 B input pixels, 4 B logits, BN values and FC2 bias.
* Roofline: attainable = min(peak, OI × DRAM BW). Time model: t = max(ops/peak, bytes/BW) per layer plus PCIe copy of input and logits.

## GPU peak sources (dense, datasheet)

* T4: 8.1 TFLOPS FP32, 130 INT8 TOPS, 260 INT4 TOPS, 320 GB/s, 70 W — https://www.nvidia.com/en-us/data-center/tesla-t4/
* L4: 30.3 TFLOPS FP32, 242.5 INT8 TOPS dense (485 with sparsity), 300 GB/s, 72 W — https://www.nvidia.com/en-us/data-center/l4/ and https://lenovopress.lenovo.com/lp1717-nvidia-l4-24gb-pcie-gen4-passive-gpu
* A100 40GB: 19.5 TFLOPS FP32, 624 INT8 TOPS dense, 1,248 INT4 TOPS, 1,555 GB/s — https://www.nvidia.com/en-us/data-center/a100/

## Caveats for the paper

* NVML power is board power; Vivado is chip power.
* Brevitas W4A4 on a GPU is FP32 fake-quant: accuracy reference, not an INT4 speed measurement.
* At batch 1 the working set fits in L2; measured time is dominated by kernel launches, so achieved points sit far below the DRAM roof.
