> **Update, 27 Dec 2026:** the 10,000-image test HAS now been run on this second version: 10,000 of 10,000 match the
> reference model on all logits, 84.48%, 3,313 cycles each (`verification_logs/rtl_10000_images.txt`). The note below
> that says it was not repeated is out of date.

# Changes from Kamal's 32x32 design

- **Starting point:** Kamal's design. The design code in `ToVivado.zip` and `ToVivado_Windows.zip` is the same.
- **Modified version:** `ToVivado_Windows_modified_2.zip`. It replaces `ToVivado_Windows_modified.zip`.
- **Status:** built in Vivado on 26 Dec. The second version passes timing at 200 MHz with 512 DSPs, and the finished
  circuit gives correct answers.

## Vivado builds of the modified version (25 and 26 Dec)

`xczu9eg-ffvb1156-2-e`, 5.0 ns clock, after place and route:

| | Original | Modified, first version | Modified, second version |
|---|---|---|---|
| Vivado version | 2024.2 | 2026.2 | 2026.2 |
| WNS at 5.0 ns | -5.110 ns (failed) | +0.214 ns (passed) | **+0.169 ns (passed)** |
| WHS | 0.038 ns | 0.007 ns | 0.006 ns |
| CLB LUTs | 159,018 | 83,121 | 91,683 |
| CLB registers | 21,435 | 39,631 | 39,541 |
| BRAM tiles | 17 | 28 | 28 |
| DSPs | 0 | 1,024, not the planned 512 | **512** |
| Power without real activity | 6.704 W | 5.002 W | 4.090 W |
| Power from 2 real images (SAIF) | not done | not done | **3.691 W** |

Compare 3.691 W only with other SAIF numbers, not with the row above it.

**Why the first version had 1,024 DSPs:** the packed multiplier works, with one DSP for two PEs. But each pair has a second DSP, `p_1_in`, that
does not multiply. It looks like the adder of the second PE's accumulator. Change 10 keeps that adder in LUTs, so
the second version has 512 DSPs and about 10% more LUTs.

## Why change it

Abdo's Vivado run of the original 32x32 design, on `xczu9eg-ffvb1156-2-e` with a 5.0 ns clock:

| | Result |
|---|---|
| WNS | -5.110 ns, so about 98.9 MHz at most, not 200 |
| DSPs | 0: every multiplier is built from LUTs, so Track C is not in the main design |
| CLB LUTs | 159,018 (58% of the chip) |

The slowest paths in that build (`timing_paths.rpt`, 5.0 ns allowed):

| Path | Delay | Cause |
|---|---|---|
| FC sums to the predicted class | 10.1 ns | 44 logic levels: ten compares in a row (change 6) |
| Weight RAM to a PE's accumulator | 8.3 ns | 77% wiring: one weight bit drives about 650 loads, up to 3.8 ns of wire (changes 1 and 9) |

Fixing only the first path would give about 118 MHz at most.

## What stayed the same

The 32x32 array, the 1 / 4 / 16 sub-array modes, output stationary, the conv loop order, the weights and
thresholds, and the 8x8 design's RTL.

## Changes to the design

| # | Original | Modified | Why | File |
|---|---|---|---|---|
| 1 | Weight, multiply and add in one cycle | Registers after the operands and after the product | Shorter path. Costs 2 cycles per conv layer | `rc_array.sv`, new `rc_pe_pair.sv` |
| 2 | LUT multipliers only | `MULT` = 0 LUT, 1 one DSP per PE, 2 two PEs per DSP (default) | Puts Track C in the main design: one DSP for two PEs (see change 10) | `rc_pe_pair.sv` |
| 3 | `gy % H`, `gx % H` | Bit mask, since H is always 32, 16 or 8 | Avoids divider logic | `rc_array.sv` |
| 4 | Read accumulators, pool, select and compare in one cycle | Three steps, with rows selected before pooling | Shorter path; 32 pooling windows instead of 256 | `rc_top.sv` |
| 5 | FC takes 1 input per cycle | `FCK` = 1, 2 or 4 inputs per cycle (default 4) | FC1 is 2% of the MACs but took 25% of the cycles | `rc_top.sv`, `pack_rc.py` |
| 6 | Largest of the 10 outputs found in one cycle | One compare per cycle | Shorter path. Costs 10 cycles | `rc_top.sv` |
| 7 | One image buffer, no memory interface | AXI4-Stream in and out, two image buffers (ping-pong) | The doctor asked for the memory interface and for overlap | new `rc_axis_top.sv`, `rc_top.sv` |
| 8 | FC product written inside a cast: `TW'(wv * ...)` | Product in its own 9-bit signal | See "Please check" below | `rc_top.sv` |
| 9 | Weights, pixels and controls go from one source to 1,024 PEs in one step | Two register stages on the way, with local copies per block of 8x8 PEs or per 8 PEs in a row. Reading the results back is also split | Shorter wires. No extra cycles: it overlaps with waiting that was already there | `rc_array.sv`, `rc_top.sv` |
| 10 | (first modified version) Accumulators in the same module as the packed multiplier | Own module `rc_acc_pair`, kept separate and marked "no DSP" | 512 DSPs instead of 1,024, confirmed in the build of 26 Dec | `rc_pe_pair.sv` |

Unused `NH = N / H` was also deleted.

**Cycles per image:** 4,111 in the original; 3,313 in the modified version with `FCK` = 4.
**Cycles between images, loading included (128-bit input):** 3,315 with ping-pong, 3,508 without.

## Changes to scripts and tests

- `run_rc.bat`: same use as Kamal's (`vivado\run_rc.bat 5.0`), updated for the new files. An optional third argument
  selects the multipliers (`MULT`).
- `validate.bat` and `validate.tcl` (new): check the answers in Vivado's own simulator, on 16 reference images and then
  32 images through the AXI interface. `validate.bat 5.0` checks the finished circuit with 2 images.
- `check_elab.tcl` and `check_dsp.tcl` (new): quick checks before the long build. Does Vivado accept the code, and does a
  pair of PEs use one DSP? `validate.bat` runs both.
- `rc_impl.tcl` stops after synthesis if the design uses more than 512 DSPs, to save the time of place and route.
- `power.bat` and `power.tcl` (new): power of the finished circuit from the switching activity of two real images (SAIF).
- `log_all.tcl` (new, 26 Dec): records the signals block by block. Asking for all signals at once got stuck.
- Optional settings `RC_TEST` and `RC_PHASE` run parts of `validate.tcl` and `power.tcl` separately. You can ignore them.
- `validate.bat 5.0` now shows its progress and gives up if no image comes out.
- `vivado\mem`: Kamal's ready-made weight files, plus 14 files with the same FC weights split up for `FCK` = 1, 2 and 4.
- Testbenches updated to match the design.

`rc_synth_top` was replaced by `rc_axis_top`, and there are two new design files. So use the `run_rc.bat` in this
package, not the original one, and unzip it into a separate folder.

The 8x8 design is not in this package. Nothing in its design code changed, and its builds are done.

## What was tested

- **Original:** 10,000 of 10,000 images match the reference, according to the project README.
- **Modified version:** tested in Verilator 5.054 with the design files in this package. Results are in
  `SIMULATION_RESULTS.txt`, inside the zip.
  - 16 of 16 reference images are correct, all 35,978 internal values in each, 3,313 cycles per image. The LUT and
    one-DSP-per-PE options pass too.
  - 32 of 32 images are correct through the AXI interface, with and without random pauses; 3,315 cycles between images.
  - Five deliberate errors were all caught.
- **In Vivado's simulator (2026.2, 26 Dec):** the same 16 of 16 and 32 of 32 images are correct, with the same cycle
  counts. The finished circuit (after place and route) is correct on 2 of 2 images.
- The 10,000-image test has not been repeated on the changed design.
- **Weight files:** match the exported model.
- **Windows scripts:** the Vivado scripts ran in 2026.2. The checks and the power step were run in parts, side by side, not
  through `validate.bat` and `power.bat`.

## Please check

1. **FC product (change 8).** Some tools may calculate the inside of `TW'(a * b)` in only 5 bits. That would give a
   wrong result for 147 of the 256 possible weight and input pairs. Verilator uses the full width, so it would not
   show this. We have not confirmed what Vivado does. If it matters, both of Kamal's zips are affected.
2. **Zero-gating in the 8x8 design (not changed).** It doubled the DSPs: 64 to 128, and 32 to 64 with packing. The
   likely cause is `live ? prod : 0` in `pe.sv` and `pe_pair.sv`. When the input is 0 the product is already 0, so
   `if (first) acc <= 32'(prod);` gives the same result and may bring the count back down.
3. **Cycle count.** `design_validation.md` says 2,932 cycles because it runs FC on the array. The RTL has a separate FC
   unit, so the paper should use the RTL's number.
4. **Power (SAIF).** The doctor asks for power measured from real images. `power.bat` does this for the 32x32 design. The
   8x8 scripts in `ToVivado.zip` are for Linux, and they compile without `-debug typical`, which AMD's simulator guide
   (UG900) asks for when recording activity. Add it to the `xelab` line before using them.
5. **Original tests in Verilator 5.054.** Even a correct design fails, for three reasons: `--unroll-count 1` in the
   `run_stage*.sh` scripts loses the test image (remove it); the testbenches read negative values as unsigned (add
   `$signed()`); and `tb_rc_top.sv` needs one more `@(posedge clk)` before `wait (done)`. With these fixed, the original
   passes 16 of 16.
