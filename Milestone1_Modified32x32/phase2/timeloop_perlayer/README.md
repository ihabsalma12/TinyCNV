# Per-layer dataflow study (Step 2.1 extension): WS, OS, OSrtl and RS on all five layers

Can each TinyCNV layer use its own dataflow on the 8×8 array, and is it worth the extra hardware?
This study runs Timeloop on every layer with every dataflow and compares them on energy, cycles,
EDP and the hardware each needs.

```bash
python3 make_configs.py     # configs/ and run_all.sh (imports arch + energies from ../timeloop)
bash run_all.sh             # timeloop-mapper, ~45 min for 18 runs on 2 cores; outputs in out/<layer>_<df>/
python3 analyse.py          # results.md and results.json, including the search-quality checks
```

## Set-up (same as ../timeloop, so the two studies agree)

* **Energies.** From Assignment #1 Part 4: DRAM 200 pJ/word, GLB 20 pJ/word, RF 1.5 pJ/word, MAC 1.0 pJ.
* **Energy totals.** Computed as pJ/MAC × MACs, because Timeloop rounds its µJ figure to 0.01.
* **Sizes.** GLB of 32,768 words; RF of 16 words per PE (1 for OSrtl); 32-bit words; 8×8 PEs; EDP objective.
* **Layers.** Shapes from `hw/rtl/tinycnv_layers.svh`. FC1 and FC2 are modelled as 1×1 convolutions.

| Dataflow | Array mapping (spatial factors pinned per layer) | RF keeps |
| --- | --- | --- |
| OS | X = Q (output columns), Y = M (output channels) | Outputs |
| OSrtl | as OS, RF = 1 word: **the dataflow the RTL implements** | Outputs (one psum) |
| WS | X = M, Y = C (input channels), psums reduced down Y | Weights |
| RS | Y = R (3 filter rows) × C (≤ 2), X = P (8 output rows); psums reduced up R | Weights, Inputs, Outputs |

Each spatial factor is the largest divisor of the layer dimension that fits 8 (for example, Conv1 C = 3 → 3, FC2 M = 10 → 5).

RS is defined only for the convs: the FC layers have R = S = P = Q = 1.

**Search quality.** Timeloop's mapper is a random search. A first attempt left the spatial factors free, and the search then settled on clearly worse maps: Conv3 OS used 32 PEs, and DRAM traffic sat above its minimum. The final runs therefore:

* pin the spatial factors;
* search 4× longer (victory condition 6,000);
* are checked by `analyse.py`.

The checks:

* **DRAM at the compulsory minimum.** The GLB holds every working set, so each run's DRAM energy must be exactly one transfer per weight, padded input and output. 17 of 18 runs pass. Conv2 RS sits 0.10 pJ/MAC above the minimum (3.15 vs 3.05), so its total may be overstated by up to that amount. That does not change any ranking.
* **Reproduction.** Conv2 and Conv3, WS and OS, reproduce the `../timeloop` 8×8 results exactly: 13.16 / 12.34 / 15.00 / 13.79 pJ/MAC at 18,432 cycles.

## Results (from results.md)

**Energy and cycles per layer.** Each cell shows pJ/MAC first, then cycles.

| Layer | OS = OSrtl | WS | RS |
| --- | --- | --- | --- |
| Conv1 | **19.03** / **6,912** (64 PEs) | 26.96 / 18,432 (24 PEs) | 20.38 / 18,432 (24 PEs) |
| Conv2 | **12.34** / **18,432** | 13.16 / 18,432 | 13.62 / 24,576 (48 PEs) |
| Conv3 | **13.79** / **18,432** | 15.00 / 18,432 | 15.06 / 24,576 (48 PEs) |
| FC1 | **250.15** / 8,192 (8 PEs) | 255.11 / **1,024** (64 PEs) | n/a |
| FC2 | **273.41** / 128 (5 PEs) | 277.81 / **16** (40 PEs) | n/a |

**Whole network.** Sums over the five layers, run one after another.

| Plan (conv1, conv2, conv3, fc1, fc2) | Cycles | Energy (µJ) | EDP vs all-OS |
| --- | ---: | ---: | ---: |
| All OS (= all OSrtl, the built design) | 52,096 | 55.82 | 1.000 |
| All WS | 56,336 | 62.04 | 1.202 |
| **Hybrid: OS, OS, OS, WS, WS** | **44,816** | 56.15 | **0.865** |

The hybrid is the per-layer minimum-EDP choice. The per-layer minimum-energy choice is all OS.

## Cost-benefit per layer

| Layer | Pick | Benefit vs the alternatives | Cost |
| --- | --- | --- | --- |
| Conv1 | OS | WS and RS reach only 24 PEs (C = 3, R = 3), so they take 2.67× the cycles. They also cost +41.7% (WS) and +7.1% (RS) energy | None: already built |
| Conv2 | OS | WS costs +6.6% energy; RS costs +10.4% energy and +33% cycles | None |
| Conv3 | OS | WS costs +8.7% energy; RS costs +9.2% energy and +33% cycles | None |
| FC1 | WS | 8× fewer cycles (8,192 → 1,024) for +2.0% energy. 81% of FC1's energy is the compulsory DRAM weight fetch, which no dataflow changes | A second array mode (see below) |
| FC2 | WS | 8× fewer cycles (128 → 16) for +1.6% energy (under 0.003 µJ); only 112 cycles in absolute terms | Comes free once FC1's mode exists |

### Why RS does not win here

RS does cut GLB energy, for example 5.30 → 2.57 pJ/MAC on Conv2. But it spends more in the RF (2.99 → 6.91), because the 16-word RF is shared by three tensors.

It also leaves a quarter of the array idle: 3 filter rows × 2 channels = 6 of the 8 rows. Conv1 is worse, with C = 3, so only 3 of 8 rows are used.

Eyeriss pairs RS with much larger per-PE scratchpads. RF size was not varied here, so this result is "RS loses with a 16-word RF", not "RS loses".

### Why OS = OSrtl matters

In all five layers the 1-word RF gives the same result as the 16-word RF. The RTL's single accumulator per PE loses nothing.

### What the FC mode would take in our RTL

This is design reasoning, not measured.

The WS mapping for FC places C across the 8 columns and M down the 8 rows. With N = 1, no weight is reused, so the gain comes entirely from spreading C across the columns. In RTL terms:

* **Inputs.** Feed 8 different input elements (one per column) instead of 1 to column 0. FC1's input is Conv3's pooled map, 64×4×4, stored with bank = x mod 8 for x = 0..3. Only banks 0–3 hold data, so 8 values per cycle needs a different write layout for Conv3's output. Without that change, 4 values per cycle gives 65,536 ÷ 32 = 2,048 FC1 cycles.
* **Weights.** 64 different weights per cycle instead of 8: each row's weight ROM read becomes 8 weights (32 bits) wide. The ROM holds the same total bits in a different aspect ratio.
* **Reduction.** Each row adds its 8 column sums. The drain path already reads one column per cycle, so one 32-bit adder per row (8 in total) can accumulate during the drain.
* **Control.** An FSM mode for FC.

Projected RTL gain: FC compute drops from 8,192 + 128 to 1,024 + 16 cycles, saving 7,280 cycles. That is 11.5% of the 63,391-cycle total, before any extra reduction cycles.

### Recommendation

Keep OS for the three conv layers; it wins on every metric.

If one more mode is added, it should be the FC C-split mode. It gives a −14.0% cycle and −13.5% EDP gain at the network level in the model, for +0.6% energy.

Its RTL gain, about 7,280 cycles, is the same size as the other measured losses: serial write-back (7,168 cycles) and tile drains (4,032 cycles). Timeloop does not model those two, and no dataflow choice removes them.

## Tie to the RTL

Timeloop's all-OSrtl total, 52,096 cycles, is exactly the RTL's MAC cycles.

The RTL measures 63,391 cycles (per-layer sum). The difference, 11,295, is exactly the overhead Timeloop leaves out:

* write-back: 7,168
* tile drains: 4,032
* FC flush and write: 90
* one cycle per layer change: 5

## Caveats

* **Word-level model.** Energy counts 32-bit words, as Assignment #1 does. W4A4 makes weights and inputs 4-bit, and WS moves 5.3× fewer on-chip bits than OS on Conv2 (14,559 vs 76,716 kbit; see results.md). An energy model that scales with bits could favour WS for the convs. Assignment #1 gives no per-bit energies, so this is not evaluated.
* **No RF-size sweep.** RF size was not varied; RS in particular depends on it.
* **Model, not measurement.** These are model numbers. Real energy comes from the Vivado power run.
