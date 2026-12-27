# FPGA energy values for Timeloop

These are estimates from Vivado 2026.2 for `xczu9eg-ffvb1156-2-e` at 200 MHz. They are not official AMD values.

Run `python fpga_energy.py` to repeat the calculation. It reads the Timeloop access counts in `access_counts/`.

| Operation | pJ | Where it comes from |
|---|---|---|
| MAC in a DSP | 2.95 | DSP power 0.498 W x 16.575 us / 2,801,664 convolution MACs |
| Partial sum in LUT RAM, 17 bits | 2.4 | LUT RAM power 0.881 W, of which 91% is counted as partial sums (17,408 of 19,208 LUTs), 2 accesses per MAC |
| Weight or pixel in LUT RAM, 4 bits | 0.7 | test circuit |
| Pixel in a register | 0.05 | all register power, 0.010 W, divided by the pixel accesses |
| Weight or pixel in block RAM, 4 bits | 5.2 | one weight bank: 1.04 mW at 200 million reads per second |
| Partial sum in block RAM, 17 bits | 8.1 | test circuit, average of a read (7.3) and a write (9.0) |
| DRAM | 0 | weights and feature maps stay on the chip |

If all the LUT RAM power were partial sums, the value would be 2.6 pJ instead of 2.4.

The test circuit (`mb.sv`, `tb.sv`, `run.tcl`) has 64 copies of each memory, used every cycle with random data. It was
placed, routed and simulated, and the power comes from the simulated activity.

Not included: wiring, LUT logic, clocks, static power, and loading the image and the weights into the chip.

| Layer, 8x8 array | WS (pJ/MAC) | OS (pJ/MAC) | RS (pJ/MAC) |
|---|---|---|---|
| Conv2 | 6.29 | 9.07 | 10.48 |
| Conv3 | 6.39 | 9.06 | 10.58 |

| Layer, 1,024 PEs | WS (pJ/MAC) | OS, our design (pJ/MAC) |
|---|---|---|
| Conv2 | 4.79 | 7.90 |
| Conv3 | 4.38 | 7.93 |

The adder trees of WS are not included.
