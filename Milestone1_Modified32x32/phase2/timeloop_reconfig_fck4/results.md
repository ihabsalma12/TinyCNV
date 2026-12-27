# Modified 32x32 design in Timeloop (4 FC inputs per cycle)

Conv layers: saved results of `../timeloop_reconfig` (hardware unchanged). FC layers: new runs.

| Layer | MAC units | Timeloop cycles | RTL cycles | pJ/MAC | DRAM | GLB | RF | Energy (uJ) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| conv1 | 1,024 | 432 | 595 | 16.15 | 9.17 | 1.38 | 4.60 | 7.143 |
| conv2 | 1,024 | 1,152 | 1,235 | 9.28 | 3.05 | 0.62 | 4.62 | 10.953 |
| conv3 | 1,024 | 1,152 | 1,195 | 10.92 | 4.36 | 0.88 | 4.68 | 12.881 |
| fc1_256 | 256 | 256 | 259 | 250.96 | 203.32 | 40.64 | 5.99 | 16.447 |
| fc2_40 | 40 | 16 | 29 | 274.34 | 223.12 | 44.31 | 5.91 | 0.176 |
| **Total** | | **3,008** | **3,313** | | | | | **47.60** |

| Design | Timeloop cycles | Energy (uJ) | Speed-up vs fixed 8x8 (52,096) |
| --- | ---: | ---: | ---: |
| 1 FC input per cycle | 3,824 | 47.55 | 13.62x |
| **4 FC inputs per cycle** | **3,008** | **47.60** | **17.32x** |

RTL overhead over Timeloop: 305 cycles (10.1%).

| Check | Values | OK |
| --- | --- | --- |
| repro_fc1_64 equals the saved fc1_64 | 1024 vs 1024 cycles, 250.212 vs 250.212 pJ/MAC | yes |
| repro_fc2_10 equals the saved fc2_10 | 64 vs 64 cycles, 274.414 vs 274.414 pJ/MAC | yes |
| fc1_256: DRAM energy at the compulsory minimum | 203.32 vs 203.32 pJ/MAC | yes |
| fc2_40: DRAM energy at the compulsory minimum | 223.12 vs 223.12 pJ/MAC | yes |
| fc1_256 uses 256 units | 256 | yes |
| fc2_40 uses 40 units | 40 | yes |
