# Reconfigurable 32×32 array: Timeloop test of the sub-array design

**The proposal.** Conv1 uses all 1,024 PEs on the whole 32×32 image. The later layers use the same PEs as sub-arrays that each hold one whole output map:

* Conv2: 4 sub-arrays of 16×16.
* Conv3: 16 sub-arrays of 8×8.

Each PE owns one output pixel, and the output channels run in time. The FC layers use part of the array.

```bash
python3 make_configs.py && bash run_all.sh && python3 analyse.py     # ~40 min, 7 runs
```

## Set-up

* **Energies.** Assignment #1 Part 4: DRAM 200, GLB 20, RF 1.5 pJ/word, MAC 1.0 pJ.
* **Sizes.** GLB of 32,768 words; 32-bit words.
* **RF.** 32 words per PE (a design parameter, chosen: Conv1 alone needs 16 accumulators). The RF keeps Outputs and Inputs and bypasses Weights, which are broadcast each cycle.
* **Architecture.** DRAM → GLB → SUB[NS] → PE[1,024]. SUB is an empty, zero-energy level that gives Timeloop the second spatial fan-out needed to split the output channels across sub-arrays.
* **Spatial factors.** Pinned per layer, as in the table below.
* **Search.**
  * The original Step 2.1 setting (victory condition 1,500), because with 1,024 PEs the longer search ran over 30 minutes on Conv1 alone.
  * `run_all.sh` stops a search with SIGINT once it has found nothing better for 4 minutes (the mapper then writes its best mapping). Only Conv1 needed that: it was stopped by hand 9 minutes after its last improvement. The other six ended normally.
* **Checks (all pass).** Every run's DRAM traffic equals the compulsory minimum, and the three conv layers and FC1-full use all 1,024 PEs.

## Results

| Layer | Sub-arrays | PEs used | Cycles | pJ/MAC | Accumulators per PE (RF use) |
| --- | --- | ---: | ---: | ---: | --- |
| Conv1 | 1 × 32×32 | 1,024 | 432 | 16.15 | 16 (+ 3 input words) |
| Conv2 | 4 × 16×16 | 1,024 | 1,152 | 9.28 | 8 (+ 24 input words) |
| Conv3 | 16 × 8×8 | 1,024 | 1,152 | 10.92 | 4 (+ 2 input words) |
| FC1, practical | 64 PEs | 64 | 1,024 | 250.21 | — |
| FC1, full | 1,024 PEs | 1,024 | 64 | 250.17 | — |
| FC2, practical | 10 PEs | 10 | 64 | 274.41 | — |
| FC2, full | 320 PEs | 320 | 2 | 273.69 | — |

**Whole network** (Timeloop compute cycles; fixed arrays from `../timeloop_arrays`, same model):

| Design | PEs | Cycles | Speed-up vs 8×8 | Utilisation | Energy | EDP vs 8×8 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Fixed 8×8 (built) | 64 | 52,096 | 1.00× | 86.0% | 55.82 µJ | 1.000 |
| Fixed 16 × 8 | 128 | 26,048 | 2.00× | 86.0% | 52.23 µJ | 0.468 |
| Fixed 32×32 | 1,024 | 9,888 | 5.27× | 28.3% | 48.42 µJ | 0.165 |
| **Reconfigurable 32×32, practical** | 1,024 | **3,824** | **13.62×** | **73.2%** | **47.55 µJ (−14.8%)** | **0.063** |
| Reconfigurable 32×32, full FC | 1,024 | 2,802 | 18.59× | 99.95% | 47.55 µJ | 0.046 |

## What the test shows

* **Valid.** The three map sizes (32, 16, 8) tile the 32×32 array exactly, so every conv layer keeps all 1,024 PEs busy. The fixed 32×32 array manages 512, 512 and 256.
* **Fastest and lowest energy of every design studied.** Against the fixed 32×32 array, the same 1,024 PEs need 2.6× fewer cycles (practical FC) and slightly less energy.
  * Each input plane is read from the GLB once and shared by all sub-arrays, so GLB energy is 0.6–1.4 pJ/MAC on the convs, against 5.3 at 8×8.
  * The accumulators stay in the PEs.
* **The FC layers decide the practical figure.** FC1 on 64 PEs is 1,024 of the 3,824 cycles (27%). Running it on all 1,024 PEs gives 2,802 cycles, but needs 1,024 weights per cycle (4,096 bits, about 57 BRAMs read in parallel at 72 bits each).
  * FC energy is 81% compulsory DRAM weight traffic in every design, so no mapping changes it.
* **The cost Timeloop confirms is per-PE storage.** Up to 16 accumulators per PE (Conv1), plus input words for reuse. Conv2 fills the whole 32-word RF.
  * At 32-bit words that is up to 1 Mbit across 1,024 PEs. Narrower accumulators (about 18 bits are enough for every layer) and fewer input words would shrink it. Synthesis has to show it fits.

## Not modelled (so the RTL will be slower and costlier than this)

* **Neighbour shifting.** Timeloop multicasts inputs from the GLB; the real design shifts each input plane across the mesh for the 3×3 window.
* **Drain, requantisation, in-array 2×2 pooling and write-back.** Estimated at 32 values per cycle: 128 + 64 + 32 cycles, plus the first plane loads. That gives about 4,100 cycles in total (my estimate, not modelled).
* **Wire energy, the 1,024-way weight fan-out in Conv1, and clock speed.** Network energy is 0 in every study here.
* **Control.** The control that reconfigures the array per layer.

The next test is an RTL prototype, bit-exact against the golden vectors, which would measure the real cycle count.

## RTL test plan, stage 0: pooling before requantisation (`../stage0/pool_before_requant.py`)

The design pools raw accumulators (max, or min for dir = 1 channels) and requantises once per pooled value, not once per pixel.

**Why it is exact.** For dir = 0, q(acc) = #{k : acc ≥ T_k} never decreases as acc grows, for any thresholds, so max over a window of q(acc) = q(max acc). For dir = 1, q never increases, so max of q(acc) = q(min acc).

Results on your Mac (numpy only):

| Test | Trained export | `export_example_random` |
| --- | --- | --- |
| dir = 1 channels (conv1, conv2, conv3) | 0, 0, 0 | 4, 7, 13 |
| 1. Golden: all pooled values of 16 images vs `conv*_pool.mem` | 114,688, **0 mismatches** | 114,688, **0 mismatches** |
| 2. Stress: random 2×2 windows on the real thresholds (near every threshold ±2, and across 1.5× the observed range) | 2,240,000, **0 mismatches** | 2,240,000, **0 mismatches** |
| 4a. Mutation: min and max swapped | 61,681 mismatches (caught) | 96,473 (caught) |
| 4b. Mutation: max everywhere (dir ignored) | not applicable | 23,606 (caught) |
| 3. Full CIFAR-10 test set, all three conv layers | 10,000 images, 71,680,000 values, **0 mismatches** | (random weights: not run) |

**Stage 0 passes.** The trained model has no dir = 1 channel (every folded BatchNorm slope is positive), so the min path only matters for other trainings. It is covered by the random-weight export.

**Hardware consequence.** The pooling comparators work on accumulators (about 18 bits, enough for every layer) instead of 4-bit values. There are 4× fewer requantisations, and the drain sends 4,096 / 2,048 / 1,024 pooled values per layer instead of 4× as many.

**Test 3: full CIFAR-10 test set** (run on your Mac with torch and torchvision): 10,000 images, 71,680,000 pooled values (7,168 per image: 4,096 + 2,048 + 1,024), **0 mismatches**. Stage 0 passes on every test.
