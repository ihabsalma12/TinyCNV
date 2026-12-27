# OS and WS on 1,024 PEs, Conv2 and Conv3 (Timeloop v3.0.3)

| Layer | Dataflow | PEs busy | Cycles | pJ/MAC | DRAM | GLB | RF | Energy (uJ) | GLB partial-sum accesses | GLB partial-sum words per cycle |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Conv2 | **OS, 4 x 16x16 (built)** | 1,024 | 1,152 | 9.28 | 3.05 | 0.62 | 4.62 | 10.953 | 8,192 | 7.1 |
| Conv2 | WS, 1 x 32x32 | 512 | 2,304 | 8.79 | 3.05 | 3.23 | 1.51 | 10.363 | 139,264 | 60.4 |
| Conv2 | WS, 2 copies | 1,024 | 1,152 | 8.79 | 3.05 | 3.23 | 1.51 | 10.370 | 139,264 | 120.9 |
| Conv3 | **OS, 16 x 8x8 (built)** | 1,024 | 1,152 | 10.92 | 4.36 | 0.88 | 4.68 | 12.881 | 4,096 | 3.6 |
| Conv3 | WS, 1 x 32x32 | 1,024 | 1,152 | 9.37 | 4.36 | 2.48 | 1.52 | 11.054 | 69,632 | 60.4 |
