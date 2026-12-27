# Results after place and route, 26 Dec 2026

Both designs: `xczu9eg-ffvb1156-2-e`, 5.0 ns clock (200 MHz), Vivado 2026.2.

| | Custom RTL (second modified version) | FINN (`match`) |
|---|---|---|
| WNS / WHS | +0.169 / 0.006 ns (passed) | +0.712 / 0.012 ns (passed) |
| Images per second | 60,332 | 64,788 |
| Cycles between images | 3,315 | 3,087 |
| Latency of the first image, loading included | 3,508 cycles, 17.5 us | 6,940 cycles, 34.7 us |
| CLB LUTs | 91,683 | 21,096 |
| CLB registers | 39,541 | 40,330 |
| BRAM tiles | 28 | 31.5 |
| DSPs | 512 | 255 |
| Power from real images (SAIF) | 3.691 W | 1.623 W |
| of which dynamic / static | 3.053 / 0.638 W | 0.997 / 0.626 W |
| Power without real activity | 4.090 W | 1.799 W |
| Energy per image (SAIF power) | 61.2 uJ | 25.1 uJ |
| Accuracy, all 10,000 test images | 84.48% (8,448 correct) | 84.48% (8,448 correct) |
| Design code simulated in Vivado | 16 of 16 and 32 of 32 images correct | 16 of 16 images correct |
| Finished circuit simulated | 2 of 2 images correct | 2 of 2 images correct |

## Against the original 32x32 design

| | Original | Custom RTL now |
|---|---|---|
| Vivado version | 2024.2 | 2026.2 |
| Clock | 98.9 MHz | 200 MHz |
| Images per second | 24,057 | 60,332 |
| CLB LUTs | 159,018 | 91,683 |
| BRAM tiles | 17 | 28 |
| DSPs | 0 | 512 |
| Power without real activity | 6.704 W | 4.090 W |

## Say this in the paper

- Power is calculated by Vivado from the activity of 2 real images. It is not measured on a board.
- Compare SAIF power only with SAIF power. The original has no SAIF number.
- The accuracy was measured by running all 10,000 CIFAR-10 test images through the RTL of both designs in the Verilator
  simulator. All 10 output values of every image are the same as in the integer model. This is the RTL before place and
  route; the finished circuits were checked with 2 images each. For FINN, the DSP cells were replaced by FINN's own
  simulation model of them.
- The original was built in Vivado 2024.2, the other two in 2026.2.
- FINN generated its code on Linux (Docker). Vitis HLS and Vivado then ran on Windows. AMD and FINN do not document this route.

## Folders

- `custom_rtl`: Vivado reports and logs of the custom RTL
- `finn`: the same for FINN
- `accuracy_10000_images`: summary, logs and testbenches of the 10,000-image test
- `checks`: logs of the simulations before the build, and of Vitis HLS

The most useful files are `timing_summary.rpt`, `utilization.rpt` and `power_saif.rpt`.
