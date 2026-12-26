# TinyCNV W4A4 spatial accelerator — baseline RTL (Phase 2, Step 2.2)

Synthesizable SystemVerilog, output-stationary 8×8 PE array, layer-reused. Verified bit-exact
against the golden integer tensors with Verilator 5.020.

## Run

```bash
./run_sim.sh ../export_example_random     # random-weight example export (16 golden images)
./run_sim.sh ../export                    # your real QAT export (python ../export.py ...)
ZG=1 ./run_sim.sh ../export               # Track A zero-gating build
```

`run_sim.sh` packs the export into `mem/` (scripts/pack_mem.py), regenerates `rtl/tinycnv_layers.svh`,
builds `tb/tb_tinycnv.sv` and runs every `golden/img*` directory. Install Verilator 5.x
(`brew install verilator` on macOS, `apt install verilator` on Ubuntu 24.04).

## Files

| File | What it is |
| --- | --- |
| `rtl/pe.sv` | PE: signed 4-bit weight × unsigned 8-bit activation, 32-bit accumulator; `ZERO_GATE` (Track A) disables the adder/register when the activation is 0 |
| `rtl/pe_array.sv` | ROWS × COLS PEs: weight broadcast along each row, activation down each column |
| `rtl/requant.sv` | Folded BN + QuantReLU: counts passed thresholds out of 15 (`dir` selects ≥ or ≤) |
| `rtl/mems.sv` | `rom_sync` (weights, thresholds, `$readmemh`) and `act_buf` (COLS-bank simple dual-port feature-map RAM). All synchronous read → BRAM |
| `rtl/tinycnv_top.sv` | Control FSM, address generators, banking, requant per row, 2×2 max-pool, write-back, FC path, argmax |
| `rtl/tinycnv_layers.svh` | Generated layer table (shapes, bases, log2 sizes, memory file names) |
| `scripts/pack_mem.py` | export/ → banked memory images in `mem/` + the layer table |
| `rtl/zg_stats.sv` | Zero-operand counters per layer (Track A instrumentation); only built when `tinycnv_top` has `STATS = 1` (the testbench sets it; leave 0 for synthesis) |
| `scripts/zero_stats.py` | Recomputes every counter from the golden data and the weights, checks the RTL values, prints the summary table |
| `tb/tb_tinycnv.sv` | Bit-accurate testbench (below) |

## Architecture

* **Dataflow: output stationary.** Row i = output channel `mt·8 + i`, column j = output pixel
  `x = qt·8 + j` of output row `p`. Each cycle one `(c, r, s)` term is applied: 8 weights (one per row)
  and 8 input pixels (one per column), 64 MACs. After `C·9` cycles every PE holds a finished sum.
  (Timeloop, Step 2.1, gives OS the lower per-word energy; see `../README.md` for the bit-weighted caveat.)
* **Conflict-free banking.** Weights: 8 ROM banks by `m mod 8`, so the 8 rows read 8 banks at one shared
  address. Feature maps: 8 RAM banks by `x mod 8`; the 8 columns always need 8 consecutive x, which land
  in 8 different banks, and a rotator (`rot = s − 1`) routes them to the right columns. Out-of-range
  pixels (the padding border) are masked to 0, so padding is never stored.
* **Ping-pong buffers.** Layer L reads buffer L mod 2 and writes the other; the image is loaded into buffer 0.
* **Requantisation and pooling.** After a tile, the 8 columns are drained one per cycle; 8 requant units
  (one per row) turn accumulators into 4-bit activations. Even output rows go to a line buffer; on the odd
  row each 2×2 max is formed on the fly and the 32 pooled values are written back, one per cycle.
* **FC layers** run on column 0: one input element per cycle broadcast to 8 rows, 8 outputs per pass.
  FC2 adds the int32 bias and tracks the argmax (ties → lowest index, as in int_ref.py).
* **Loop order per conv layer:** `mt` (channel tile) → `pp` (pooled row) → `qt` (column tile) → `dp` (row 2pp+dp).

Memory sizes for TinyCNV with 8×8: weight ROM 11,254 × 4 bit per bank; threshold ROM 22 × 481 bit per
bank; feature-map RAM 512 × 8 bit per bank, 8 banks × 2 buffers.

## Verification (Step 2.2(d))

The testbench checks, for every image: every conv accumulator before requantisation and every 4-bit
activation as it is drained (conv1 32,768, conv2 16,384, conv3 8,192 checks), every pooled value written
back (7,168), FC1 accumulators and activations (128), all 10 logits and the prediction: **64,650 checks
per image**.

| Run (example export, random weights) | Result |
| --- | --- |
| Baseline, 16 golden images | 16 / 16 pass, 0 mismatches |
| `ZERO_GATE=1`, 16 golden images | 16 / 16 pass, 0 mismatches (gating does not change results) |
| Negative test: one conv2 weight changed by +1 | fails at once: `L1 acc m3 y1 x0 got 176 expected 172` |
| `verilator --lint-only -Wall` on the RTL | clean apart from file-name / unused-parameter notes |
| Real QAT export, Verilator 5.044 (macOS), baseline and `ZERO_GATE=1` | 16 / 16 pass each, 0 mismatches, 63,390 cycles each |

Rerun on the real export before the milestone; the random model always predicts class 4, so only the
real model makes the prediction check meaningful.

## Measured cycles (Verilator, cycle-accurate)

| Layer | MACs | Cycles | Ideal (MACs ÷ 64) | PE utilisation |
| --- | ---: | ---: | ---: | ---: |
| Conv1 | 442,368 | 13,313 | 6,912 | 51.9 % |
| Conv2 | 1,179,648 | 21,633 | 18,432 | 85.2 % |
| Conv3 | 1,179,648 | 20,033 | 18,432 | 92.0 % |
| FC1 | 65,536 | 8,265 | 1,024 | 12.4 % |
| FC2 | 640 | 147 | 10 | 6.8 % |
| **Total** | **2,867,840** | **63,391** | **44,810** | **70.7 %** |

The counts follow exactly from the schedule: per conv tile pair `2·(C·9 + 1 flush + 8 drain) + 32 writes`,
per FC pass `C + 1 + 8`, plus one cycle per layer. (The DUT's own `cycles` output reads 63,390: it stops before the final
bookkeeping cycle.) Where the 18,581 lost cycles go:

| Overhead | Cycles |
| --- | ---: |
| FC layers on one column (FC1 8,192 compute cycles vs 1,024 ideal; FC2 128 vs 10) | 7,286 |
| Serial write-back of pooled values (32 per tile pair: conv1 4,096, conv2 2,048, conv3 1,024) | 7,168 |
| Flush + drain after each tile (9 per tile: conv1 2,304, conv2 1,152, conv3 576) | 4,032 |
| FC flush + write (9 per pass: FC1 72, FC2 18) + 1 per layer | 95 |

Latency in seconds = cycles × the post-route clock period from Vivado (spec §4); no clock is assumed here.

## Zero-operand counters (Track A)

Every run also prints, per image and layer, a `ZSTAT` line from `rtl/zg_stats.sv`. A *slot* is one PE in
one cycle with `en = 1`:

| Counter | Meaning |
| --- | --- |
| `en` | all enabled slots (compute cycles × 64) |
| `real` | slots that compute a MAC of the network (2,867,840 per image) |
| `pad0` | real MACs whose activation is a padding zero (conv borders) |
| `data0` | real MACs whose activation is a stored zero (ReLU / quantiser output 0) |
| `wz` | real MACs with a ≠ 0 but w = 0 (what a weight-side gate would add) |
| `gated` | all enabled slots with a = 0, idle FC columns included: exactly what `pe.sv` skips with `ZERO_GATE = 1` |

`run_sim.sh` writes the lines to `zstats_ZG<ZG>.txt`, then `scripts/zero_stats.py` recomputes each counter
from the golden tensors and the exported weights, reports mismatches, and writes the sums over all images
to `zstats_ZG<ZG>.json`. The testbench also reads the `live` signal of all 64 PE instances (`pe_skip`):
it must equal `gated` with `ZERO_GATE = 1` and be 0 with `ZERO_GATE = 0`, which proves that the counter
measures what the gate actually does.

Checked on the random example export (16 images, both builds): 0 counter mismatches, `pe_skip = gated`;
a changed log value is reported as a mismatch. The percentages from the random model mean nothing, so
report only the real-export numbers.

Since `gated` counts slots, it is a measure of switching activity, not of power: the power saving comes
from Vivado with SAIF (step 4 below).

## Next steps (ranked by cycles they recover, from the table above)

1. Overlap drain and write-back with the next tile's compute (double-buffer the accumulators):
   up to 11,200 cycles.
2. Use all 8 columns for FC (split C across columns, add an 8-input adder tree per row): FC1 from
   8,192 to 1,024 compute cycles.
3. Synthesize in Vivado: add `rtl/*.sv`, include dir `rtl/`, top `tinycnv_top`, set `MEM_DIR` to the
   absolute path of `mem/`. The longest combinational path is likely accumulator mux → 15 comparators →
   max-pool in the drain stage; register the requant output if timing fails.
4. Track A ablation: build with `ZERO_GATE=0/1`, simulate real CIFAR-10 images, dump `.saif`, compare
   Vivado dynamic power. Cycles are identical by construction (gating, not skipping).
