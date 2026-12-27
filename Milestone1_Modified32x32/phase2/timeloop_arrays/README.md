# Array-size sweep (Step 2.1 extension): how big, and what shape, should the PE array be?

Timeloop runs OS on all five layers, plus WS on the two FC layers, for six arrays: 4×4, 8×8 (built), 16 rows × 8 columns, 8 × 16, 16 × 16 and 32 × 32.

The RTL was also simulated at every size, to see what the model leaves out.

```bash
python3 make_configs.py && bash run_all.sh && python3 analyse.py     # Timeloop: ~3 h, 42 runs
python3 rtl_check/rtl_projection.py                                    # RTL schedule formula per size
bash rtl_check/run_size.sh 16 8 ../export                              # simulate the RTL at 16 x 8
```

## Set-up

Same as `../timeloop_perlayer`:

* **Energies.** Assignment #1 Part 4: DRAM 200, GLB 20, RF 1.5 pJ/word, MAC 1.0 pJ.
* **Sizes.** GLB of 32,768 words; RF of 16 words per PE; 32-bit words.
* **Mapping.** Spatial factors pinned to the largest divisor that fits; 4× longer search.

Rows hold output channels (M) and columns hold output pixels along a row (Q), as in the RTL. Only the PE count and mesh change between runs.

**Checks (all 49 pass):**

* Every run's DRAM traffic is at the compulsory minimum.
* The 8×8 runs equal `../timeloop_perlayer`.
* The 4×4 conv runs equal the original `../timeloop` study (17.34 and 18.79 pJ/MAC).

## Results

**Model (Timeloop, compute cycles only).** OS on every layer:

| Array | PEs | Cycles | Speed-up | Utilisation | Energy | PE-cycles (size × time) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 4×4 | 16 | 191,808 | 0.27× | 93.4% | 70.00 µJ (+25.4%) | 0.92 |
| **8×8 (built)** | 64 | 52,096 | 1.00× | 86.0% | 55.82 µJ | 1.00 |
| **16 × 8** | 128 | 26,048 | **2.00×** | **86.0%** | 52.23 µJ (**−6.4%**) | **1.00** |
| 8 × 16 | 128 | 39,424 | 1.32× | 56.8% | 53.79 µJ (−3.6%) | 1.51 |
| 16×16 | 256 | 19,712 | 2.64× | 56.8% | 50.21 µJ (−10.1%) | 1.51 |
| 32×32 | 1,024 | 9,888 | 5.27× | 28.3% | 48.42 µJ (−13.3%) | 3.04 |

Speed-up, energy change and PE-cycles are all relative to 8×8.

With the FC mode from the per-layer study (WS on FC1 and FC2), 16 × 8 reaches 22,408 cycles (2.32×) at 100% utilisation.

**RTL, simulated with the trained export and 16 golden images:**

| Array | Cycles (design counter) | Speed-up | Bit-exact? |
| --- | ---: | ---: | --- |
| 8×8 | 63,390 | 1.00× | 16/16 |
| **16 × 8** | **35,321** | **1.79×** | **16/16, RTL unchanged** |
| 16×16 | 30,169 | 2.10× | No: Conv3 wrong |
| 8 × 16 | 52,062 | 1.22× | No: Conv3 wrong |
| 4×4 | 207,907 | 0.30× | No: Conv1 wrong |
| 32×32 | 28,488 (schedule formula, not simulated) | 2.23× | Not run: needs the same fixes |

The cycle counts for every size equal the RTL schedule formula in `rtl_check/rtl_projection.py`, which reproduces 63,391 (the per-layer sum) at 8×8.

The three failures show what the RTL assumes:

* **Columns wider than the map.** With 16 columns, Conv3's 8-pixel-wide map is narrower than the array, and the RTL does not mask the unused columns.
* **Too few banks.** With 4 columns, Conv1's input needs 768 words per feature-map bank, but each bank holds 512.

So any column count other than 8 needs those two fixes. Their cycle counts are what the schedule gives, not a verified design.

## 32 × 32: checked, and poorly used as expected

| | Model (Timeloop) | RTL schedule |
| --- | --- | --- |
| Cycles | 9,888 (5.27×) | 28,488 (2.23×) |
| Utilisation | 28.3% | — |
| PEs busy per layer | Conv1 512, Conv2 512, Conv3 256, FC1 32, FC2 10 of 1,024 | — |
| Energy | 48.42 µJ (−13.3%) | — |
| With the FC mode | 7,842 cycles (6.64×), 35.7% utilisation | — |

* **The shape limits it.** Filling 32 × 32 needs a layer with M ≥ 32 and Q ≥ 32 at once. Conv1 is 32 wide but has only M = 16; Conv2 is 16 wide and Conv3 8 wide. So at most half the array works on any conv layer (a quarter on Conv3), and the FC layers use 32 and 10 PEs.
* **In the RTL it would gain little.** Each tile pair writes a full 32 × 16 block of pooled values, one per cycle, even where the map is narrower. Write-back would take 16,384 cycles, 57.5% of the total and more than the MACs (9,888).
  * Even writing only the valid values (7,168), write-back would still be 37% of a 19,272-cycle total (3.29×).
* **The cost is large.** 1,024 MACs: 512 DSPs with Track C packing (20.3% of the ZU9EG), 1,024 without (40.6%). Plus 32 feature-map and 32 weight banks, and broadcast wires that each drive 32 PEs, which wire energy and clock speed would pay for but the model does not.
* **Per PE it is the worst option.** RTL speed-up divided by the PE ratio over 8×8: 0.90 for 16 × 8, 0.14 for 32 × 32. 32 × 32 is only 1.24× faster than 16 × 8 for 8× the PEs.

## What the numbers say

1. **Shape matters more than size.** Every conv layer has at least 16 output channels (M ≥ 16) and at least 8 output columns (Q ≥ 8).
   * 16 rows × 8 columns fits all three convs exactly. It doubles the speed and keeps 86% utilisation, so size × time (PE-cycles) is unchanged.
   * 8 × 16 and 16×16 leave half the columns idle on Conv3 (Q = 8), and their PE-cycles rise by 51%.
2. **Bigger arrays use less energy in the model.** Each GLB read is broadcast to more PEs. Conv2's GLB energy goes 10.30 → 5.30 → 4.05 → 2.80 pJ/MAC for 4×4 → 8×8 → 16 × 8 → 16×16.
   * Timeloop charges nothing for wires (network energy 0 in every study here), so these savings are an upper bound. Longer broadcast wires cost energy and clock speed in silicon.
3. **The RTL gains less than the model.** Serial write-back (one pooled value per cycle) is 7,168 cycles at 8×8 and 16 × 8, whatever the array size.
   * At 16 × 8 it is 20.3% of all cycles, so the measured gain is 1.79× instead of 2.00×.
   * Scaling the array further only pays if write-back is widened too.
4. **The FPGA is not the limit.** With Track C packing (2 MACs per DSP), 16 × 8 needs 64 DSPs and 16×16 needs 128. That is 2.5% and 5.1% of the ZU9EG's 2,520 (DS891).

## Cost-benefit and recommendation

| Option | Benefit | Cost |
| --- | --- | --- |
| **16 × 8** | 1.79× measured (2.00× model), −6.4% energy (model), same utilisation | 64 more MACs. 16 weight and threshold banks and 16 requantisers instead of 8. Each pixel wire drives 16 PEs instead of 8. **No RTL change: verified bit-exact** |
| 16×16 | 2.10× (schedule), −10.1% energy (model) | 4× the PEs for 57% utilisation; 16 feature-map banks; RTL fixes for maps narrower than the array |
| 8 × 16 | 1.22× (schedule) | Worse than 16 × 8 on every metric, plus the same RTL fixes |
| 4×4 | none | 3.3× slower, +25.4% energy |
| 32×32 | 2.23× (schedule), −13.3% energy (model) | 16× the PEs for 28% utilisation; write-back dominates; same RTL fixes |

**Recommendation:** if the array grows, make it 16 rows × 8 columns.

* It is the only larger option that keeps utilisation, runs on the existing RTL, and is already verified.
* Pair it with a wider write-back, which becomes the largest remaining loss.
* Add the FC mode to take the model to 2.32×.

## Caveats

* **Missing costs.** Wire energy, clock fan-out and GLB bandwidth are not modelled, so larger arrays look better here than they will in silicon. The post-route clock from Vivado decides how much of the speed-up survives.
* **Energy is a model.** All energies are Timeloop model numbers; only the cycles are measured, from the RTL simulations.
