# CMP627 TinyCNV — Phase 2 inputs: integer export, golden model, Timeloop study

| Path | Purpose |
| --- | --- |
| `export.py` | Spec §2.2 unified export from ONE Brevitas W4A4 checkpoint: PyTorch weights, integer `.mem` files, golden layer-by-layer vectors, QONNX for FINN, plus a verification report |
| `int_ref.py` | Bit-exact integer reference model. Reads only the exported files; the RTL must match it bit for bit |
| `export_example_random/` | Example output from **random, untrained weights** (pipeline test, 16 golden images). Use it to build testbenches now; replace with a real export when the QAT checkpoint exists |
| `hw/` | Step 2.2 baseline RTL (SystemVerilog), memory packer and bit-accurate testbench; see `hw/README.md` |
| `timeloop/` | Step 2.1 study: WS vs OS on Conv2/Conv3, 8x8 and 4x4 PEs, configs + raw Timeloop outputs + summary |

`export.py` imports `tinycnv.py` from `../phase1/`.

## 1. Export (run on the trained checkpoint)

```bash
pip install brevitas torchvision onnx onnxoptimizer
python export.py --ckpt ../phase1/ckpt/w4a4.pt --golden 16 --n-images 10000
python int_ref.py --export export          # re-checks every golden file against the integer model
```

`export/report.json` gives, over the CIFAR-10 test set: mismatching elements at every quantised stage (integer model vs Brevitas), prediction agreement, Top-1 of both, the largest |accumulator| seen per layer, and the fraction of zero activations entering each layer (Track A input).

### Conventions this fixes for the RTL

* **BatchNorm folding = 15 integer thresholds per output channel** (spec §2.2 allows this; it is what FINN's MultiThreshold does, so RTL and FINN share one requantisation). The 4-bit output is the count of thresholds passed: `acc >= T_k` (dir 0) or `acc <= T_k` (dir 1, channels whose folded BN slope is negative). No multiplier, divider or square root after the MACs. Derivation is in the `export.py` docstring.
* **Weights are −7…7**, not −8…7: Brevitas' default weight quantiser uses a narrow range. Activations 0…15, input pixels 0…255, FC2 bias int32.
* **Accumulator widths** from those ranges (worst case = fan-in × 7 × max activation, + bias for FC2): Conv1 48,195 → 17 bits signed; Conv2 15,120 → 15; Conv3 30,240 → 16; FC1 107,520 → 18; FC2 6,749 → 14. A 32-bit accumulator covers every layer and matches the int32 bias.
* **Argmax ties pick the lowest class index** (numpy convention). Brevitas' float logits break exact integer ties arbitrarily; in the pipeline test every prediction disagreement (7 of 2,000 and 4 of 1,000 images) was such a tie.
* **File formats** (one value per line, hex, two's complement, `$readmemh`-ready):

| File | Width | Layout |
| --- | --- | --- |
| `weights/<layer>_w.mem` | 1 hex digit (4-bit signed) | conv `[M][C][3][3]`, fc `[OUT][IN]`; FC1 IN index = c·16 + h·4 + w |
| `weights/<layer>_thr.mem` | 8 hex digits (int32) | `[M][15]`, k = 1…15 |
| `weights/<layer>_dir.mem` | 1 hex digit | `[M]` |
| `weights/fc2_bias.mem` | 8 hex digits | `[10]` |
| `golden/imgNNN/input.mem` | 2 hex digits (uint8) | `[3][32][32]` |
| `golden/imgNNN/<layer>_acc.mem` | 8 hex digits | `[M][H][W]` full resolution, before requantisation |
| `golden/imgNNN/<layer>_act.mem` | 1 hex digit | `[M][H][W]` after thresholds, before pooling |
| `golden/imgNNN/<layer>_pool.mem` | 1 hex digit | `[M][H/2][W/2]` |
| `golden/imgNNN/fc1_acc.mem`, `fc1_act.mem`, `fc2_logits.mem`, `label.txt` | | |

Padding is not stored: the RTL generates the zero border.

### Pipeline test (random weights, random images — not accuracy results)

`python export.py --calibrate-random --synthetic` (BN statistics and quantiser scales set on random images; some BN gammas flipped negative to exercise dir = 1):

* 2,000 images: **0 mismatching elements** at every stage (input, conv1–3 act and pool, fc1 act; 77.9 M values), max FC2 logit difference 6.1 × 10⁻⁵ LSB, prediction agreement 99.65 % (all 7 differences are integer ties).
* `int_ref.py` re-check of the written golden files: 48 of 48 stage files match.
* QONNX export: Quant ×11, Conv ×3, BatchNormalization ×4, Relu ×4, MaxPool ×3, Reshape, Gemm ×2.

## 2. Timeloop study (Step 2.1)

`timeloop/make_configs.py` writes 10 configurations (the 8 of the study plus 2 RTL-matched runs); `run_all.sh` runs `timeloop-mapper`; `summarize.py` builds `results.md`/`results.json`. Run here with Timeloop v3.0.3 (legacy YAML, as in Assignment 1). Numbers below are Timeloop output, not estimates.

**Inputs and their sources**

* Energies: Assignment #1 Part 4 — DRAM 200 pJ/word, GLB 20 pJ/word, RF 1.5 pJ/word, MAC 1.0 pJ/op (passed as an ERT; network energy reported as 0).
* Layers: spec §2.1. Conv2 C16 M32 P=Q16; Conv3 C32 M64 P=Q8; R=S=3.
* Arrays: 8x8 and 4x4 (the spec's examples). Design parameters, chosen and stated: GLB 32,768 words (smallest power of two above the Conv3 working set of 25,728 words), RF 16 words per PE, one 32-bit word size at every level, no bandwidth limits (cycles = MACs ÷ PEs used).
* Dataflows pinned by constraints, all tiling left to the mapper (random-pruned, 15,000-mapping budget, EDP objective): **WS** = array over M × C, RF keeps only weights, P/Q innermost; **OS** = array over Q × M, RF keeps only outputs, C/R/S innermost.

**Results**

| Run | Cycles | Util. | Energy (µJ) | pJ/MAC | DRAM | GLB | RF | GLB accesses | RF accesses | On-chip kbit if W/I 4-bit, psum 32-bit |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| conv2 WS 8x8 | 18,432 | 1.00 | 15.52 | 13.16 | 3.05 | 7.61 | 1.51 | 448,576 | 1,184,256 | 14,559 |
| conv2 OS 8x8 | 18,432 | 1.00 | 14.56 | 12.34 | 3.05 | 5.30 | 2.99 | 312,896 | 2,351,104 | 76,716 |
| conv3 WS 8x8 | 18,432 | 1.00 | 17.69 | 15.00 | 4.36 | 8.11 | 1.52 | 478,336 | 1,198,080 | 14,849 |
| conv3 OS 8x8 | 18,432 | 1.00 | 16.27 | 13.79 | 4.36 | 5.44 | 2.99 | 320,640 | 2,355,200 | 76,764 |
| conv2 OSrtl 8x8 (1-word RF) | 18,432 | 1.00 | 14.56 | 12.34 | 3.05 | 5.30 | 2.99 | 312,896 | 2,351,104 | 76,716 |
| conv3 OSrtl 8x8 (1-word RF) | 18,432 | 1.00 | 16.27 | 13.79 | 4.36 | 5.44 | 2.99 | 320,640 | 2,355,200 | 76,764 |
| conv2 WS 4x4 | 73,728 | 1.00 | 24.37 | 20.66 | 3.05 | 15.11 | 1.51 | 890,944 | 1,184,256 | 24,586 |
| conv2 OS 4x4 | 73,728 | 1.00 | 20.46 | 17.34 | 3.05 | 10.30 | 2.99 | 607,808 | 2,351,104 | 77,896 |
| conv3 WS 4x4 | 73,728 | 1.00 | 26.54 | 22.50 | 4.36 | 15.61 | 1.52 | 920,704 | 1,198,080 | 24,876 |
| conv3 OS 4x4 | 73,728 | 1.00 | 22.17 | 18.79 | 4.36 | 10.44 | 2.99 | 615,552 | 2,355,200 | 77,943 |

(Per-level columns are pJ per MAC.)

**What the numbers say**

* Every mapping keeps all PEs busy, so cycles depend only on array size: 18,432 on 8x8, 73,728 on 4x4 — 4× fewer, exactly the PE ratio.
* 8x8 also costs less energy than 4x4 in every case (e.g. conv2 OS 12.34 vs 17.34 pJ/MAC), because a wider array multicasts each GLB read to more PEs.
* With the Assignment #1 per-word energies, **OS beats WS on both layers** (8x8: −6.2 % on Conv2, −8.1 % on Conv3): OS cuts GLB accesses by about a third and pays with twice the RF accesses, which are 13× cheaper per word.
* Weighting the same access counts by W4A4 widths reverses the picture: WS moves about **5× fewer on-chip bits**, because OS's RF traffic is 32-bit partial sums while WS's is 4-bit weights. Which matters more on the FPGA depends on how RF (registers/LUTRAM) and GLB (BRAM) energy scale with width — the per-word model cannot settle that, so the paper should show both views and state the choice.
* DRAM energy is identical across dataflows (only compulsory loads: the GLB holds each layer).
* **RTL-matched runs (OSrtl).** The RTL keeps one 32-bit psum per PE (its accumulator), not the 16-word RF of the study. Rerunning OS on 8x8 with a 1-word RF gives **identical** cycles, energy and access counts for both layers (Conv2 12.34, Conv3 13.79 pJ/MAC). The reason: in OS, weights and inputs bypass the RF and are read from the GLB every cycle whatever the RF depth, and each MAC costs one psum read and one update in the RF either way; the deeper RF only changes the loop order, not the traffic. So the OS-over-WS result holds exactly for the dataflow the RTL implements. The mapper's OSrtl loop nest has the RTL's structure: spatial M8 × Q8 (rows = output channels, columns = output pixels) and C, R, S reduced inside the PE. Only the order of the outer tile loops differs (mapper Q → M → P, RTL mt → pp → qt → dp), which changes no traffic because the GLB holds the whole layer.
* Chosen tilings are in `timeloop/results.md`; e.g. Conv3 WS 8x8 holds one 3×3 filter (9 weights) per PE and runs P8 × Q8 under it; Conv2 OS 8x8 holds 16 psums per PE (P4 × M4) and reduces C16 × R3 × S3 innermost.
