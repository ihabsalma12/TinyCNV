# TinyCNV on AMD FINN (Phase 3)

FINN turns the trained network into hardware: every layer becomes its own block, and all blocks work at the same time.
It uses the same trained QONNX model as
the custom RTL, with no retraining. FINN version: main branch, commit `893210c`.

**`match` was built in Vivado and Vitis HLS 2026.2 on 26 Dec.** `half` and `quarter` were only simulated.

## Results after place and route (`match`, 26 Dec)

Both designs: `xczu9eg-ffvb1156-2-e`, 5.0 ns clock (200 MHz), Vivado 2026.2.

| | FINN `match` | Custom RTL, second version |
|---|---|---|
| WNS / WHS | +0.712 / 0.012 ns (passed) | +0.169 / 0.006 ns (passed) |
| Cycles between images | 3,087 | 3,315 |
| Images/s at 200 MHz | 64,788 | 60,332 |
| Latency of the first image | 6,940 cycles, 34.7 us | 3,508 cycles, 17.5 us |
| CLB LUTs | 21,096 | 91,683 |
| CLB registers | 40,330 | 39,541 |
| BRAM tiles | 31.5 | 28 |
| DSPs | 255 | 512 |
| Power from 2 real images (SAIF) | 1.623 W | 3.691 W |
| Energy per image | 25.1 uJ | 61.2 uJ |

- The finished FINN circuit is correct on 2 of 2 images, with all their logits. The code before the build, with the real
  HLS blocks, is correct on 16 of 16 images (160 of 160 logits).
- Power is calculated by Vivado, not measured on a board.
- Both latencies include loading the image.

## Results before the build

These are simulations and FINN's own estimates. For `match`, use the table above.

| | match | half | quarter | custom RTL, modified version |
|---|---|---|---|---|
| Cycles between images (simulated) | **3,087** | 6,144 | 12,326 | 3,315 (simulated) |
| Latency of one image, cycles (simulated, 4 hand-written blocks) | 6,708 | 12,750 | 24,830 | 3,313, without loading |
| Images/s if the clock reaches 200 MHz | 64,788 | 32,552 | 16,226 | about 60,000 |
| Multipliers working in parallel | 945 | 473 | 237 | 1,024 |
| DSP (FINN **estimate**) | 237 | 123 | 66 | 512 after the build |
| BRAM, 18 Kb blocks (FINN **estimate**) | 125 | 75 | 49 | |
| LUT (FINN **estimate**, too low) | 5,837 | 4,357 | 3,196 | |

- 200 MHz is confirmed for `match` only. For `half` and `quarter` it is a target, not a result.
- FINN counts 0 LUTs for the matrix blocks, so the real LUT number is higher (21,096 for `match`).
- Two 18 Kb blocks are one "Block RAM Tile" in Vivado's report.
- Latency is higher than in the custom RTL because the image passes through a chain of separate blocks.
- In these simulations, 4 of the blocks are hand-written copies (see "What was checked").

## Folding: what we chose and why

Folding means how much of a layer is computed at once. PE is the number of outputs computed in parallel. SIMD is the
number of inputs each of them takes per cycle. A layer needs `positions x (outputs / PE) x (inputs / SIMD)` cycles.
The slowest layer sets the speed of the whole chain, so extra hardware in a faster layer is wasted.

| Layer | match PE, SIMD | cycles | half | quarter |
|---|---|---|---|---|
| conv1 | 16, 9 | 3,072 | 8, 9 | 4, 9 |
| conv2 | 8, 48 | 3,072 | 8, 24 | 4, 24 |
| conv3 | 16, 24 | 3,072 | 8, 24 | 4, 24 |
| fc1 | 4, 8 | 2,048 | 2, 8 | 1, 8 |
| fc2 | 1, 1 | 640 | 1, 1 | 1, 1 |

- **match** aims at the custom RTL's speed (3,315 cycles) with a similar number of multipliers (945 against 1,024), so
  the comparison is fair. The three conv layers take exactly the same time, so none waits for another.
- **half** and **quarter** show the trade between area and speed. They are the fallback if `match` misses timing.
- The first layer's window block uses `parallel_window` in `match` and `half`. Without it that block alone needs
  9,216 cycles.
- FINN's quick sizing gave the buffer before fc1 only 2 words in `quarter`. Simulation showed 18,213 cycles per image
  in place of 12,288. We set that buffer to one full image (128 words) in all options; `quarter` now needs 12,326.

The files are `folding/*.json` (our choice) and `build/<option>/final_hw_config.json` (with FINN's buffer sizes).

## What was checked, and what was not

| Check | Result |
|---|---|
| All weights, thresholds and biases in the FINN model against the Phase 2 export | identical |
| Streamlined FINN model on the 16 golden images, every layer output | 144 of 144 identical |
| Simulation of the whole design in Verilator, 16 images, at full speed and with random pauses | all 160 logits identical, all 3 options |
| FINN's own C++ for the 4 HLS blocks, compiled with g++, on the golden layer data | identical, all 3 options |
| Our top file against FINN's own stitching script | same connections |
| `vivado/tb_finn.sv`, the testbench for Vivado, run in Verilator | works, same numbers |

**Accuracy: 84.48%** (8,448 of 10,000 test images). On 26 Dec all 10,000 images went through the `match` design in
Verilator, with the real Vitis HLS blocks. All 10 logits of every image are the same as in the Phase 2 integer model.

Limits of these checks:

- FINN writes 4 blocks (three max-pools and the last adder) as C++ for Vitis HLS. The Verilator
  simulation uses hand-written Verilog copies of them (`sim/hls_standins.sv`). The real
  blocks were tested on 26 Dec with `match`: same answers, but a latency of 6,940 cycles in place of 6,708.
- The multipliers were simulated with FINN's behavioural model, not with the real DSP cells.
- Not done: FINN's own cppsim and rtlsim, packaging as a Vivado IP (step 6), and any Vivado build of `half` or `quarter`.
- The scripts for steps 1 to 5 ran in Vivado 2026.2 on 26 Dec. Two fixes were needed, both in this package: one for
  three FINN files (next point), and recording the power signals block by block. The HLS and power steps were run in parts.

- **Fixed on 26 Dec (evening): `ERROR: [VRFC 10-3380] identifier 'IN_WIDTH_PADDED' is used before its declaration`** in step 2.
  FINN writes `ConvolutionInputGenerator_rtl_0/1/2_wrapper.v` with two parameters declared after the port list that uses
  them, and `xvlog` refuses that. They are now declared in the module header, with the same values. Nothing else in the
  design changed. Steps 1 and 2 were run again on the fixed package in 2026.2: `VALIDATE_OK`, 16 of 16 images, the same 6,940 and
  3,087 cycles. It was not tested in 2024.2.

## Steps for the person with Vivado (Windows)

FINN itself only supports Linux. These steps use the files FINN already generated, so FINN and Docker are not needed.
AMD and FINN do not document this route, so the paper should mention it. For `match` the steps are already done.

Needs Vivado and Vitis HLS, version 2024.2 or later. **Use the same Vivado version as for the custom RTL**, so that the
comparison is fair. The part is `xczu9eg-ffvb1156-2-e`. The computer with Vivado 2026.2 that built the custom RTL accepts
this part, so its licence is fine. If the custom RTL moves to another part, use that part here too (see "Other part").

**What to expect:** with 2026.2 the results should be the ones in the table at the top. With 2024.2 the answers and the cycle
counts should be the same, but LUTs, WNS and power will differ a little, because each version places the circuit differently.
Write the Vivado version next to every number.

Unzip into a **new, empty** short folder such as `C:\fk2`, not over an older version. Open the "Vivado Command Prompt" of your version:

    cd /d C:\fk2\vivado

**1. C++ to Verilog for the 4 HLS blocks.** Must end with `HLS_OK`.

    hls.bat match

`hls.bat` looks for Vitis next to Vivado and picks the right program. If it cannot find it, give it the full path (change
it to yours) and run `hls.bat match` again:

    set FINN_HLS=C:\AMDDesignTools\2026.2\Vitis\bin\vitis-run.bat

The same step by hand, after `set FINN_OPTION=match`:

| Version | Command |
|---|---|
| 2026.2 | `vitis-run --mode hls --tcl hls.tcl` |
| 2024.2 | `vitis_hls -f hls.tcl`, or the 2026.2 command |

`vitis_hls` no longer exists from 2025.1 on.

**2. Are the answers correct?** Simulates 16 images and prints a line after each one. Must end with `VALIDATE_OK`. The `SIM_RESULT` line has the latency
and the cycles per image for the final table.

    vivado -mode batch -log validate.log -source validate.tcl -tclargs match hls

**3. Does it fit and meet the clock?** (period 5.0 ns, 8 threads)

    vivado -mode batch -log impl.log -source impl.tcl -tclargs match hls 5.0 8 xczu9eg-ffvb1156-2-e

Look at the `FINN_SUMMARY` line. If `wns_ns` is negative, run again with the period 5.0 - wns_ns, rounded up. Example:
wns_ns = -0.4 gives 5.4. Only a run that prints `TIMING_OK` counts. Search the log for "readmem": a missing weight
file makes every number meaningless.

**4. Is the finished circuit still correct?** Use the folder of the run that passed step 3.

    vivado -mode batch -log netlist.log -source validate.tcl -tclargs match hls out_match_hls_xczu9eg-ffvb1156-2-e_T5.0

**5. Power with real images.** Same folder, same period.

    vivado -mode batch -log power.log -source power.tcl -tclargs out_match_hls_xczu9eg-ffvb1156-2-e_T5.0 5.0

The compile step before the simulation prints nothing for several minutes. That is normal. If `nets_matched` is low, the
power number cannot be used.

**6. The stitched design as one Vivado IP** (optional)

    vivado -mode batch -log ip.log -source package_ip.tcl -tclargs match hls

If there is time, repeat with `half`. **Send back:** every line starting with `HLS_`, `SIM_RESULT`, `VALIDATE`,
`FINN_SUMMARY`, `TIMING_` or `POWER_SUMMARY`, the `.rpt` files from the `out_...` folder, and the full log of anything
that failed.

### If there is no Vitis HLS

Skip step 1 and write `standin` in place of `hls` in all commands. The 4 small blocks are then our hand-written
Verilog, not FINN output. **The report must say so.**

### Other part

Only if `xczu9eg` stops working. Before step 1: `set FINN_PART=xczu7ev-ffvc1156-2-e`. In steps 3 and 6 write that part in the command. The custom RTL
must be built on the same part.

## The official FINN flow (Linux with Vivado and Vitis HLS 2024.2 or later)

This is the full flow the assignment describes: cppsim, HLS, IP stitching, simulation of the stitched IP, and place and
route. In a FINN checkout at commit `893210c3918371cde59fdb58731393e77e5b6042`, set the Xilinx paths as FINN's
"Getting Started" page says, copy this `finn` folder into the checkout as `tinycnv`, then (change the path to yours):

    export FINN_XILINX_PATH=/opt/Xilinx FINN_XILINX_VERSION=2024.2
    ./run-docker.sh python tinycnv/scripts/official_finn_build.py match

The results go to `official_match/`. We ran it up to code generation (`--dry`), where it gives the same configuration.
Everything after that is untested.

## Filling the final table

| Column | Where it comes from |
|---|---|
| Accuracy | 84.48% (see above) |
| Post-route clock | `fmax_mhz` in `FINN_SUMMARY`, only with `TIMING_OK` |
| Latency | `first_image_latency_cycles` from step 2 x clock period |
| Throughput | 1 / (`cycles_per_image` from step 2 x clock period) |
| LUT, BRAM, DSP | `clb_luts`, `bram_tiles`, `dsps` in `FINN_SUMMARY` |
| Power | `total_w` in `POWER_SUMMARY` |

## Folders

| Path | Content |
|---|---|
| `models/` | cleaned model, streamlined model (`02_streamlined.onnx`), golden inputs and outputs |
| `folding/` | the three folding files |
| `build/<option>/report/` | FINN's estimates |
| `build/<option>/src/` | generated Verilog, weights, HLS C++, FINN's original stitching script |
| `vivado/` | scripts and testbench for steps 1 to 6 |
| `scripts/`, `docker/`, `sim/` | how all of this was made and tested |

To repeat our part (needs Docker; it reads the exported model from `Milestone1_Modified32x32/phase2`, next to `finn`):

    docker build -t finn-slim:893210c docker
    bash scripts/run.sh 01_clean.py
    bash scripts/run.sh 02_streamline_check.py
    bash scripts/check_all.sh match half quarter
    bash scripts/run.sh 07_check_stitching.py match half quarter
    bash scripts/08_check_testbench.sh match
    python scripts/make_zip.py
