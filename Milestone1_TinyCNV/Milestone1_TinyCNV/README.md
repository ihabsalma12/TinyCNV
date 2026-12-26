# CMP627 TinyCNV — Phase 1 Milestone: Analysis, GPU Baseline & RTL Verification

W4A4 TinyCNV on CIFAR-10, accelerated three ways (GPU, custom RTL, FINN). This package holds the five
Phase 1 milestone deliverables required by the project specification (§5). Every number below comes from
a file in this package; the file is named next to it.

| # | Deliverable (spec §5) | Status | Where |
| --- | --- | --- | --- |
| 1 | Trained Brevitas TinyCNV checkpoint (≥78% accuracy) | **84.47%** W4A4 (FP32 84.35%) | `phase1/ckpt/w4a4.pt`, `phase1/ckpt/fp32.pt` |
| 2 | Workload / Roofline analysis | Done | `phase1/results/workload.json`, `phase1/results/roofline_T4.png`, `phase1/results/amdahl_T4.png`, `docs/TinyCNN_Phase1_Workload_Profiling.docx` |
| 3 | GPU benchmark results | Done (Tesla T4) | `phase1/results/gpu_results.json` |
| 4 | Timeloop dataflow exploration YAML models | 10 models run | `phase2/timeloop/configs/*.yaml`, `phase2/timeloop/out/`, `phase2/timeloop/results.md` |
| 5 | Custom RTL passing bit-accurate simulation on all layers | **16 / 16 images, 0 mismatches** | `phase2/hw/`, log in `phase2/hw/sim_logs/` |

## 1. Trained checkpoint

* Model (spec §2.1): Conv1 3→16, Conv2 16→32, Conv3 32→64 (3×3, pad 1, BN, ReLU, 2×2 max pool), FC1 1024→64 (BN, ReLU), FC2 64→10.
  Definition: `phase1/tinycnv.py`; training: `phase1/train.py` (FP32 first, then W4A4 QAT warm-started from FP32).
* Quantisation (spec §2.2): 8-bit unsigned input (x/255, no normalisation), 4-bit signed weights (narrow range −7…7),
  4-bit unsigned activations, int32 bias on the FC2 logits.
* Top-1 on the full CIFAR-10 test set (10,000 images): W4A4 Brevitas **84.47%**, FP32 **84.35%** (`gpu_results.json`).
  The bit-exact integer model of the exported W4A4 network scores **84.48%**, agreeing with Brevitas on 99.99% of
  predictions (`phase2/export/report.json`).
* Unified export from this one checkpoint (spec §2.2): PyTorch state dict, integer `.mem` files and 16 golden
  images of layer-by-layer vectors, and a QONNX graph for FINN (`phase2/export/`, made by `phase2/export.py`).
  BatchNorm is folded into 15 integer thresholds per channel, so no floating point remains at inference.

## 2. Workload and Roofline analysis

* 89,648 weights, 2,867,840 MACs (5,735,680 ops) per image; the three convolutions hold 97.7% of the MACs.
* Compulsory traffic per image at batch 1: FP32 430,224 B, INT8 108,672 B, W4A4 56,616 B.
* T4 roofs (datasheet): 8.1 TFLOPS FP32, 130 TOPS INT8, 260 TOPS INT4, 320 GB/s. At batch 1 the FP32 convolutions
  are compute-bound and FC1/FC2 memory-bound; in INT8 and W4A4 every layer is memory-bound.
* Amdahl (T4, FP32, batch 1), measured: Conv2D 52.6% of time → at most 2.11×; Conv2D + FC 76.3% → at most 4.22×.
* Files: `phase1/workload.py` → `workload.json`; `phase1/plots.py` → the two figures; the team write-up is the docx;
  `phase1/page/phase1_explainer.html` is an interactive walk-through (open in a browser).

## 3. GPU baseline (Tesla T4, full test set, CUDA events, NVML board power)

| Metric | FP32 B=1 | FP32 B=64 | W4A4-sim B=1 | W4A4-sim B=64 |
| --- | ---: | ---: | ---: | ---: |
| Top-1 (%) | 84.35 | 84.35 | 84.47 | 84.47 |
| Latency, mean (ms/img) | 0.661 | 0.0139 | 11.99 | 0.197 |
| Throughput (FPS) | 1,471 | 70,637 | 83.3 | 5,127 |
| Board power, average (W) | 28.4 | 55.6 | 32.2 | 33.3 |
| Energy (mJ/img) | 19.3 | 0.79 | 387.0 | 6.50 |
| Efficiency (GOPS/W) | 0.30 | 7.28 | 0.015 | 0.88 |

W4A4-sim is Brevitas fake-quantisation in FP32: it checks accuracy, not INT4 speed. NVML reports board power,
not chip power. Script: `phase1/gpu_benchmark.py`.

## 4. Timeloop dataflow exploration (spec Step 2.1)

* Energies from Assignment #1 (DRAM 200, GLB 20, RF 1.5 pJ/word; MAC 1.0 pJ). Layers Conv2 and Conv3.
* Weight-stationary vs output-stationary, 8×8 and 4×4 PE arrays (8 models), plus 2 models with a 1-word RF per PE
  that match the RTL exactly.
* Result: 8×8 takes 4× fewer cycles than 4×4 (18,432 vs 73,728) at lower energy; OS beats WS per word
  (Conv2 12.34 vs 13.16 pJ/MAC, Conv3 13.79 vs 15.00). The RTL-matched 1-word-RF runs give identical numbers,
  so the choice holds for the built design. Bit-weighted for W4A4, WS moves about 5× fewer on-chip bits;
  `phase2/README.md` discusses both views.
* Reproduce: `cd phase2/timeloop && python3 make_configs.py && bash run_all.sh && python3 summarize.py`
  (Timeloop v3 legacy YAML, as in Assignment #1).

## 5. Custom RTL, verified bit-accurate (spec Step 2.2)

* SystemVerilog, output-stationary 8×8 PE array (4-bit weight × 8-bit activation, 32-bit accumulator), banked
  weight ROMs and feature-map RAMs with ping-pong buffers, threshold requantisation, 2×2 max pool, FC on the
  array, FSM running all five layers in sequence. Track A hook: `ZERO_GATE` operand gating.
* Testbench (`phase2/hw/tb/tb_tinycnv.sv`) checks every conv accumulator, every 4-bit activation, every pooled
  value, FC1 accumulators and activations, all 10 logits and the prediction against the golden integer tensors:
  **64,650 checks per image**.
* Result on the real export, Verilator 5.044: **16 / 16 images pass, 0 mismatches**, for both the baseline and
  the `ZERO_GATE=1` build; 63,390 cycles per image (Conv1 13,313, Conv2 21,633, Conv3 20,033, FC1 8,265,
  FC2 147). Full log: `phase2/hw/sim_logs/real_export_sim_ZG0_ZG1.txt`.
* Zero-operand counters in the same runs: 42.3% of MACs see a zero activation (10.6% padding, 31.7% ReLU zeros);
  the gate suppresses 50.4% of enabled PE cycles.
* Reproduce (needs Verilator ≥ 5.0 and Python 3 with numpy):
  ```
  cd phase2/hw
  bash run_sim.sh ../export          # baseline
  ZG=1 bash run_sim.sh ../export     # Track A zero-gating build
  ```

## Reproducing the software results

```
pip install torch torchvision brevitas nvidia-ml-py matplotlib onnx onnxscript onnxoptimizer
cd phase1
python workload.py                                         # workload.json
python gpu_benchmark.py --fp32 ckpt/fp32.pt --w4a4 ckpt/w4a4.pt   # on a CUDA GPU
python plots.py --gpu T4 --measured results/gpu_results.json
cd ../phase2
python export.py --ckpt ../phase1/ckpt/w4a4.pt --golden 16 --n-images 10000
python int_ref.py --export export                          # re-checks every golden file
```

Each folder's own `README.md` has the full method, definitions and caveats.
