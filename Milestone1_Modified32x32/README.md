# CMP627 TinyCNV: Phase 1 milestone, modified 32x32 reconfigurable design

The five deliverables of the project specification, section 5, checked again on 27 Dec 2026. Start with
`docs/Phase1_Milestone_Report_32x32.docx`. This package replaces `Milestone1_TinyCNV.zip`, which described the 8x8 design.

| # | Deliverable | Result | Files | Evidence |
| --- | --- | --- | --- | --- |
| 1 | Brevitas checkpoint, at least 78% | **84.47%** (W4A4), 10,000 images | `phase1/ckpt/w4a4.pt` (FP32: `fp32.pt`) | `verification_logs/checkpoint_accuracy.txt`, `checkpoint_vs_export.txt` |
| 2 | Workload and Roofline analysis | done, T4 | `phase1/workload.py`, `phase1/results/`, `docs/TinyCNN_Phase1_Workload_Profiling.docx` | `workload.json` regenerates byte for byte |
| 3 | GPU benchmark | done, Tesla T4 | `phase1/results/gpu_results.json`, `gpu_results_graph.json` | measured 12-13 Dec 2026, not repeated |
| 4 | Timeloop YAML models | OS and WS on 1,024 PEs, plus the 8x8 study | `phase2/timeloop*/configs/*.yaml` (list below) | `results.md` and `out/` in each folder |
| 5 | RTL, bit-accurate on all layers | **16/16 golden images, every checked value; 10,000/10,000 test images** | `phase2/hw_reconfig/` | `verification_logs/rtl_*.txt` |

## Run it again

```bash
# 1  checkpoint (needs torch, brevitas, and CIFAR-10's test_batch file)
cd phase1
python verify_checkpoint.py . ckpt <cifar-10-batches-py/test_batch>
python verify_export.py . ckpt ../phase2            # exported weights = checkpoint weights
# 2  workload and figures
python workload.py && python plots.py --gpu T4 --measured results/gpu_results.json
# 3  GPU (needs a CUDA GPU)
python gpu_benchmark.py --fp32 ckpt/fp32.pt --w4a4 ckpt/w4a4.pt
# 4  Timeloop v3.0.3
cd ../phase2/timeloop_reconfig_ws && python3 make_configs.py && bash run_all.sh && python3 analyse.py
# 5  RTL (Verilator 5)
cd ../hw_reconfig && bash run_verify.sh              # QUICK=1 for the golden images only
bash sim_10k/run_10k.sh <cifar-10-batches-py/test_batch>     # Linux, g++ 10 or later
```

## Which Timeloop models belong to the design

| Layer | YAML | Hardware |
| --- | --- | --- |
| Conv1, Conv2, Conv3 | `phase2/timeloop_reconfig/configs/conv1.yaml`, `conv2.yaml`, `conv3.yaml` | 1,024 PEs as 1, 4 or 16 sub-arrays, output stationary |
| FC1, FC2 | `phase2/timeloop_reconfig_fck4/configs/fc1_256.yaml`, `fc2_40.yaml` | separate FC unit, 4 inputs per cycle |
| Conv2, Conv3 alternatives | `phase2/timeloop_reconfig_ws/configs/*_WS_*.yaml` | weight stationary on the same 1,024 PEs |

The other FC files in `timeloop_reconfig` (1 input per cycle, or FC on the whole array) are options that were not built.
`timeloop` (8x8 and 4x4, WS and OS), `timeloop_perlayer` (adds RS) and `timeloop_arrays` (six array sizes) are the
studies that led to this design.

## Known limits

* The best epoch was chosen on the test set (`train.py`), so 84.47% is slightly optimistic. Say so in the paper.
* W4A4 on the GPU is Brevitas fake quantisation in FP32: an accuracy check, not INT4 speed.
* Timeloop gives WS lower energy than OS on 1,024 PEs. The report explains why OS was still built.
* The RTL pools before it requantises, so there are no 4-bit activations before pooling to compare. Accumulators and
  pooled outputs are compared. Pooling first gives the same result (`phase2/stage0/pool_before_requant.py`).
* `verification_logs/earlier_logs_25-26Dec.txt` is the log that came with the RTL package.

`MANIFEST.sha256` lists a checksum for every file.
