# All 10,000 CIFAR-10 test images, 26 Dec 2026 (Verilator 5.054)

| Test | Images equal to the reference model | Correct class | Accuracy | Cycles per image |
|---|---|---|---|---|
| Custom RTL core (`rc_top`), all 10 outputs compared | 10,000 of 10,000 | 8,448 | 84.48% | 3,313 |
| Custom RTL with AXI interface (`rc_axis_top`), class compared | 10,000 of 10,000 | 8,448 | 84.48% | 3,315 |
| FINN `match` with the real HLS blocks, all 10 outputs compared | 10,000 of 10,000 | 8,448 | 84.48% | 3,087 |

- The integer reference model also has 8,448 correct.
- Images: the official test set (`cifar-10-binary.tar.gz`, MD5 `c32a1d4ab5d03f1284b67883e8d87530`).
- Each test was split into 3 parts of about 3,333 images, run at the same time.
- Each test also caught a deliberate error in one image.
- The first try of the custom RTL core test showed wrong answers. The testbench read `done` of the previous image. It now
  waits one more clock, like `tb_rc_top.sv`. The design was not changed.
- This tests the RTL, not the placed and routed circuit. In FINN, AMD's DSP cells are replaced by FINN's simulation model.
