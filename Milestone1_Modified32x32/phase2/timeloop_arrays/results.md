# Array-size sweep: OS on all layers, WS on the FC layers (Timeloop, EDP objective)

Rows = output channels (M), columns = output pixels (Q). Energies: Assignment #1 Part 4. RF 16 words/PE, GLB 32,768 words, 32-bit words. Network wire energy, clock fan-out and GLB bandwidth are not modelled.

## Per layer (OS)

| Array | Layer | PEs used / PEs | Cycles | pJ/MAC | GLB pJ/MAC | Energy (µJ) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 4x4 | conv1 | 16 / 16 | 27,648 | 24.03 | 10.92 | 10.631 |
| 4x4 | conv2 | 16 / 16 | 73,728 | 17.34 | 10.30 | 20.459 |
| 4x4 | conv3 | 16 / 16 | 73,728 | 18.79 | 10.44 | 22.169 |
| 4x4 | fc1 | 4 / 16 | 16,384 | 252.65 | 45.33 | 16.558 |
| 4x4 | fc2 | 2 / 16 | 320 | 279.41 | 52.31 | 0.179 |
| 8x8 | conv1 | 64 / 64 | 6,912 | 19.03 | 5.92 | 8.419 |
| 8x8 | conv2 | 64 / 64 | 18,432 | 12.34 | 5.30 | 14.561 |
| 8x8 | conv3 | 64 / 64 | 18,432 | 13.79 | 5.44 | 16.271 |
| 8x8 | fc1 | 8 / 64 | 8,192 | 250.15 | 42.83 | 16.394 |
| 8x8 | fc2 | 5 / 64 | 128 | 273.41 | 46.31 | 0.175 |
| 16x8 | conv1 | 128 / 128 | 3,456 | 17.78 | 4.67 | 7.866 |
| 16x8 | conv2 | 128 / 128 | 9,216 | 11.09 | 4.05 | 13.086 |
| 16x8 | conv3 | 128 / 128 | 9,216 | 12.54 | 4.19 | 14.796 |
| 16x8 | fc1 | 16 / 128 | 4,096 | 248.90 | 41.58 | 16.312 |
| 16x8 | fc2 | 10 / 128 | 64 | 271.41 | 44.31 | 0.174 |
| 8x16 | conv1 | 128 / 128 | 3,456 | 17.78 | 4.67 | 7.866 |
| 8x16 | conv2 | 128 / 128 | 9,216 | 11.09 | 4.05 | 13.086 |
| 8x16 | conv3 | 64 / 128 | 18,432 | 13.79 | 5.44 | 16.271 |
| 8x16 | fc1 | 8 / 128 | 8,192 | 250.15 | 42.83 | 16.394 |
| 8x16 | fc2 | 5 / 128 | 128 | 273.41 | 46.31 | 0.175 |
| 16x16 | conv1 | 256 / 256 | 1,728 | 16.53 | 3.42 | 7.313 |
| 16x16 | conv2 | 256 / 256 | 4,608 | 9.84 | 2.80 | 11.612 |
| 16x16 | conv3 | 128 / 256 | 9,216 | 12.54 | 4.19 | 14.796 |
| 16x16 | fc1 | 16 / 256 | 4,096 | 248.90 | 41.58 | 16.312 |
| 16x16 | fc2 | 10 / 256 | 64 | 271.41 | 44.31 | 0.174 |
| 32x32 | conv1 | 512 / 1024 | 864 | 15.91 | 2.79 | 7.037 |
| 32x32 | conv2 | 512 / 1024 | 2,304 | 9.22 | 2.18 | 10.875 |
| 32x32 | conv3 | 256 / 1024 | 4,608 | 11.92 | 3.56 | 14.059 |
| 32x32 | fc1 | 32 / 1024 | 2,048 | 248.28 | 40.96 | 16.271 |
| 32x32 | fc2 | 10 / 1024 | 64 | 271.41 | 44.31 | 0.174 |

## FC layers: OS vs WS

| Array | Layer | OS cycles | WS cycles | OS pJ/MAC | WS pJ/MAC |
| --- | --- | ---: | ---: | ---: | ---: |
| 4x4 | fc1 | 16,384 | 4,096 | 252.65 | 262.61 |
| 4x4 | fc2 | 320 | 80 | 279.41 | 288.81 |
| 8x8 | fc1 | 8,192 | 1,024 | 250.15 | 255.11 |
| 8x8 | fc2 | 128 | 16 | 273.41 | 277.81 |
| 16x8 | fc1 | 4,096 | 512 | 248.90 | 252.61 |
| 16x8 | fc2 | 64 | 8 | 271.41 | 275.31 |
| 8x16 | fc1 | 8,192 | 512 | 250.15 | 253.86 |
| 8x16 | fc2 | 128 | 8 | 273.41 | 275.81 |
| 16x16 | fc1 | 4,096 | 256 | 248.90 | 251.36 |
| 16x16 | fc2 | 64 | 4 | 271.41 | 273.31 |
| 32x32 | fc1 | 2,048 | 64 | 248.28 | 249.49 |
| 32x32 | fc2 | 64 | 2 | 271.41 | 272.06 |

## Whole network

| Array | Plan | PEs | Cycles | Speed-up vs 8×8 OS | Utilisation | Energy (µJ) | Energy vs 8×8 OS | EDP vs 8×8 OS | PE-cycles vs 8×8 OS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 4x4 | all OS | 16 | 191,808 | 0.27× | 93.4% | 70.00 | 1.254 | 4.617 | 0.92 |
| 4x4 | OS convs + WS FCs | 16 | 179,280 | 0.29× | 100.0% | 70.65 | 1.266 | 4.356 | 0.86 |
| 8x8 | all OS | 64 | 52,096 | 1.00× | 86.0% | 55.82 | 1.000 | 1.000 | 1.00 |
| 8x8 | OS convs + WS FCs | 64 | 44,816 | 1.16× | 100.0% | 56.15 | 1.006 | 0.865 | 0.86 |
| 16x8 | all OS | 128 | 26,048 | 2.00× | 86.0% | 52.23 | 0.936 | 0.468 | 1.00 |
| 16x8 | OS convs + WS FCs | 128 | 22,408 | 2.32× | 100.0% | 52.48 | 0.940 | 0.404 | 0.86 |
| 8x16 | all OS | 128 | 39,424 | 1.32× | 56.8% | 53.79 | 0.964 | 0.729 | 1.51 |
| 8x16 | OS convs + WS FCs | 128 | 31,624 | 1.65× | 70.8% | 54.04 | 0.968 | 0.588 | 1.21 |
| 16x16 | all OS | 256 | 19,712 | 2.64× | 56.8% | 50.21 | 0.899 | 0.340 | 1.51 |
| 16x16 | OS convs + WS FCs | 256 | 15,812 | 3.29× | 70.8% | 50.37 | 0.902 | 0.274 | 1.21 |
| 32x32 | all OS | 1024 | 9,888 | 5.27× | 28.3% | 48.42 | 0.867 | 0.165 | 3.04 |
| 32x32 | OS convs + WS FCs | 1024 | 7,842 | 6.64× | 35.7% | 48.50 | 0.869 | 0.131 | 2.41 |

## Hardware the array needs (RTL banking scheme, ZU9EG has 2,520 DSPs)

| Array | PEs | DSPs (1 MAC/DSP) | DSPs (Track C, 2 MACs/DSP) | Share of ZU9EG DSPs (Track C) | Feature-map banks | Weight banks |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 4x4 | 16 | 16 | 8 | 0.3% | 4 | 4 |
| 8x8 | 64 | 64 | 32 | 1.3% | 8 | 8 |
| 16x8 | 128 | 128 | 64 | 2.5% | 8 | 16 |
| 8x16 | 128 | 128 | 64 | 2.5% | 16 | 8 |
| 16x16 | 256 | 256 | 128 | 5.1% | 16 | 16 |
| 32x32 | 1024 | 1024 | 512 | 20.3% | 32 | 32 |

## Search-quality checks

| Run | Check | Values | OK |
| --- | --- | --- | --- |
| 16x16_conv1_OS | DRAM at compulsory minimum | 9.17 vs 9.17 | yes |
| 16x16_conv2_OS | DRAM at compulsory minimum | 3.05 vs 3.05 | yes |
| 16x16_conv3_OS | DRAM at compulsory minimum | 4.36 vs 4.36 | yes |
| 16x16_fc1_OS | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| 16x16_fc1_WS | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| 16x16_fc2_OS | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| 16x16_fc2_WS | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| 16x8_conv1_OS | DRAM at compulsory minimum | 9.17 vs 9.17 | yes |
| 16x8_conv2_OS | DRAM at compulsory minimum | 3.05 vs 3.05 | yes |
| 16x8_conv3_OS | DRAM at compulsory minimum | 4.36 vs 4.36 | yes |
| 16x8_fc1_OS | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| 16x8_fc1_WS | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| 16x8_fc2_OS | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| 16x8_fc2_WS | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| 32x32_conv1_OS | DRAM at compulsory minimum | 9.17 vs 9.17 | yes |
| 32x32_conv2_OS | DRAM at compulsory minimum | 3.05 vs 3.05 | yes |
| 32x32_conv3_OS | DRAM at compulsory minimum | 4.36 vs 4.36 | yes |
| 32x32_fc1_OS | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| 32x32_fc1_WS | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| 32x32_fc2_OS | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| 32x32_fc2_WS | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| 4x4_conv1_OS | DRAM at compulsory minimum | 9.17 vs 9.17 | yes |
| 4x4_conv2_OS | DRAM at compulsory minimum | 3.05 vs 3.05 | yes |
| 4x4_conv3_OS | DRAM at compulsory minimum | 4.36 vs 4.36 | yes |
| 4x4_fc1_OS | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| 4x4_fc1_WS | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| 4x4_fc2_OS | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| 4x4_fc2_WS | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| 8x16_conv1_OS | DRAM at compulsory minimum | 9.17 vs 9.17 | yes |
| 8x16_conv2_OS | DRAM at compulsory minimum | 3.05 vs 3.05 | yes |
| 8x16_conv3_OS | DRAM at compulsory minimum | 4.36 vs 4.36 | yes |
| 8x16_fc1_OS | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| 8x16_fc1_WS | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| 8x16_fc2_OS | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| 8x16_fc2_WS | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| 8x8_conv1_OS | DRAM at compulsory minimum | 9.17 vs 9.17 | yes |
| 8x8_conv2_OS | DRAM at compulsory minimum | 3.05 vs 3.05 | yes |
| 8x8_conv3_OS | DRAM at compulsory minimum | 4.36 vs 4.36 | yes |
| 8x8_fc1_OS | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| 8x8_fc1_WS | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| 8x8_fc2_OS | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| 8x8_fc2_WS | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| 8x8_conv1_OS | matches ../timeloop_perlayer | 6,912 cycles | yes |
| 8x8_conv2_OS | matches ../timeloop_perlayer | 18,432 cycles | yes |
| 8x8_conv3_OS | matches ../timeloop_perlayer | 18,432 cycles | yes |
| 8x8_fc1_OS | matches ../timeloop_perlayer | 8,192 cycles | yes |
| 8x8_fc1_WS | matches ../timeloop_perlayer | 1,024 cycles | yes |
| 8x8_fc2_OS | matches ../timeloop_perlayer | 128 cycles | yes |
| 8x8_fc2_WS | matches ../timeloop_perlayer | 16 cycles | yes |

## Mappings

### 16x16_conv1_OS

```
DRAM [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
| for Q in [0:1)
GLB [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
|   for Q in [0:2)
|     for P in [0:16)
|       for C in [0:3)
|         for R in [0:3)
|           for M in [0:16) (Spatial-Y)
|             for Q in [0:16) (Spatial-X)
RF [ Outputs:2 (2) ]
|               for P in [0:2)
|                 for S in [0:3)
```

### 16x16_conv2_OS

```
DRAM [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
| for M in [0:2)
GLB [ Weights:2304 (2304) Inputs:5184 (5184) Outputs:4096 (4096) ]
|   for S in [0:3)
|     for R in [0:3)
|       for M in [0:16) (Spatial-Y)
|         for Q in [0:16) (Spatial-X)
RF [ Outputs:16 (16) ]
|           for P in [0:16)
|             for C in [0:16)
```

### 16x16_conv3_OS

```
DRAM [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
| for M in [0:2)
GLB [ Weights:9216 (9216) Inputs:3200 (3200) Outputs:2048 (2048) ]
|   for M in [0:2)
|     for P in [0:2)
|       for C in [0:4)
|         for R in [0:3)
|           for M in [0:16) (Spatial-Y)
|             for Q in [0:8) (Spatial-X)
RF [ Outputs:4 (4) ]
|               for P in [0:4)
|                 for S in [0:3)
|                   for C in [0:8)
```

### 16x16_fc1_OS

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:16)
GLB [ Weights:4096 (4096) Inputs:64 (64) Outputs:64 (64) ]
|   for C in [0:16)
|     for M in [0:16) (Spatial-Y)
RF [ Outputs:4 (4) ]
|       for M in [0:4)
|         for C in [0:4)
```

### 16x16_fc1_WS

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:4)
GLB [ Weights:16384 (16384) Inputs:256 (256) Outputs:64 (64) ]
|   for M in [0:4)
|     for C in [0:16)
|       for C in [0:16) (Spatial-Y)
|         for M in [0:16) (Spatial-X)
RF [ Weights:1 (1) ]
|           for Q in [0:1)
```

### 16x16_fc2_OS

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for Q in [0:1)
|     for M in [0:10) (Spatial-Y)
RF [ Outputs:1 (1) ]
|       for C in [0:64)
```

### 16x16_fc2_WS

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for C in [0:4)
|     for C in [0:16) (Spatial-Y)
|       for M in [0:10) (Spatial-X)
RF [ Weights:1 (1) ]
|         for Q in [0:1)
```

### 16x8_conv1_OS

```
DRAM [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
| for Q in [0:2)
GLB [ Weights:432 (432) Inputs:1836 (1836) Outputs:8192 (8192) ]
|   for P in [0:4)
|     for R in [0:3)
|       for M in [0:16) (Spatial-Y)
|         for Q in [0:8) (Spatial-X)
RF [ Outputs:16 (16) ]
|           for Q in [0:2)
|             for P in [0:8)
|               for S in [0:3)
|                 for C in [0:3)
```

### 16x8_conv2_OS

```
DRAM [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
| for Q in [0:2)
GLB [ Weights:4608 (4608) Inputs:2880 (2880) Outputs:4096 (4096) ]
|   for P in [0:4)
|     for M in [0:16) (Spatial-Y)
|       for Q in [0:8) (Spatial-X)
RF [ Outputs:8 (8) ]
|         for P in [0:4)
|           for S in [0:3)
|             for R in [0:3)
|               for M in [0:2)
|                 for C in [0:16)
```

### 16x8_conv3_OS

```
DRAM [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
| for M in [0:2)
GLB [ Weights:9216 (9216) Inputs:3200 (3200) Outputs:2048 (2048) ]
|   for M in [0:2)
|     for P in [0:2)
|       for C in [0:4)
|         for R in [0:3)
|           for M in [0:16) (Spatial-Y)
|             for Q in [0:8) (Spatial-X)
RF [ Outputs:4 (4) ]
|               for P in [0:4)
|                 for S in [0:3)
|                   for C in [0:8)
```

### 16x8_fc1_OS

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:16)
GLB [ Weights:4096 (4096) Inputs:64 (64) Outputs:64 (64) ]
|   for C in [0:16)
|     for M in [0:16) (Spatial-Y)
RF [ Outputs:4 (4) ]
|       for M in [0:4)
|         for C in [0:4)
```

### 16x8_fc1_WS

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:4)
GLB [ Weights:16384 (16384) Inputs:256 (256) Outputs:64 (64) ]
|   for M in [0:8)
|     for C in [0:16)
|       for C in [0:16) (Spatial-Y)
|         for M in [0:8) (Spatial-X)
RF [ Weights:1 (1) ]
|           for Q in [0:1)
```

### 16x8_fc2_OS

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for Q in [0:1)
|     for M in [0:10) (Spatial-Y)
RF [ Outputs:1 (1) ]
|       for C in [0:64)
```

### 16x8_fc2_WS

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for M in [0:2)
|     for C in [0:4)
|       for C in [0:16) (Spatial-Y)
|         for M in [0:5) (Spatial-X)
RF [ Weights:1 (1) ]
|           for Q in [0:1)
```

### 32x32_conv1_OS

```
DRAM [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
| for P in [0:2)
GLB [ Weights:432 (432) Inputs:1836 (1836) Outputs:8192 (8192) ]
|   for P in [0:2)
|     for M in [0:16) (Spatial-Y)
|       for Q in [0:32) (Spatial-X)
RF [ Outputs:8 (8) ]
|         for P in [0:8)
|           for S in [0:3)
|             for R in [0:3)
|               for C in [0:3)
```

### 32x32_conv2_OS

```
DRAM [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
| for Q in [0:1)
GLB [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
|   for Q in [0:1)
|     for M in [0:32) (Spatial-Y)
|       for Q in [0:16) (Spatial-X)
RF [ Outputs:16 (16) ]
|         for P in [0:16)
|           for S in [0:3)
|             for R in [0:3)
|               for C in [0:16)
```

### 32x32_conv3_OS

```
DRAM [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
| for Q in [0:1)
GLB [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
|   for Q in [0:1)
|     for M in [0:32) (Spatial-Y)
|       for Q in [0:8) (Spatial-X)
RF [ Outputs:16 (16) ]
|         for P in [0:8)
|           for S in [0:3)
|             for R in [0:3)
|               for M in [0:2)
|                 for C in [0:32)
```

### 32x32_fc1_OS

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:4)
GLB [ Weights:16384 (16384) Inputs:256 (256) Outputs:64 (64) ]
|   for C in [0:4)
|     for M in [0:32) (Spatial-Y)
RF [ Outputs:2 (2) ]
|       for M in [0:2)
|         for C in [0:64)
```

### 32x32_fc1_WS

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:16)
GLB [ Weights:4096 (4096) Inputs:64 (64) Outputs:64 (64) ]
|   for M in [0:2)
|     for C in [0:2)
|       for C in [0:32) (Spatial-Y)
|         for M in [0:32) (Spatial-X)
RF [ Weights:1 (1) ]
|           for Q in [0:1)
```

### 32x32_fc2_OS

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for Q in [0:1)
|     for M in [0:10) (Spatial-Y)
RF [ Outputs:1 (1) ]
|       for C in [0:64)
```

### 32x32_fc2_WS

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for C in [0:2)
|     for C in [0:32) (Spatial-Y)
|       for M in [0:10) (Spatial-X)
RF [ Weights:1 (1) ]
|         for Q in [0:1)
```

### 4x4_conv1_OS

```
DRAM [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
| for Q in [0:2)
GLB [ Weights:432 (432) Inputs:1836 (1836) Outputs:8192 (8192) ]
|   for P in [0:16)
|     for M in [0:2)
|       for S in [0:3)
|         for C in [0:3)
|           for M in [0:4) (Spatial-Y)
|             for Q in [0:4) (Spatial-X)
RF [ Outputs:16 (16) ]
|               for Q in [0:4)
|                 for P in [0:2)
|                   for R in [0:3)
|                     for M in [0:2)
```

### 4x4_conv2_OS

```
DRAM [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
| for Q in [0:2)
GLB [ Weights:4608 (4608) Inputs:2880 (2880) Outputs:4096 (4096) ]
|   for P in [0:16)
|     for M in [0:4)
|       for S in [0:3)
|         for R in [0:3)
|           for M in [0:4) (Spatial-Y)
|             for Q in [0:4) (Spatial-X)
RF [ Outputs:4 (4) ]
|               for Q in [0:2)
|                 for M in [0:2)
|                   for C in [0:16)
```

### 4x4_conv3_OS

```
DRAM [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
| for M in [0:2)
GLB [ Weights:9216 (9216) Inputs:3200 (3200) Outputs:2048 (2048) ]
|   for P in [0:8)
|     for M in [0:4) (Spatial-Y)
|       for Q in [0:4) (Spatial-X)
RF [ Outputs:16 (16) ]
|         for Q in [0:2)
|           for S in [0:3)
|             for R in [0:3)
|               for M in [0:8)
|                 for C in [0:32)
```

### 4x4_fc1_OS

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:128)
GLB [ Weights:512 (512) Inputs:8 (8) Outputs:64 (64) ]
|   for C in [0:4)
|     for M in [0:4) (Spatial-Y)
RF [ Outputs:16 (16) ]
|       for M in [0:16)
|         for C in [0:2)
```

### 4x4_fc1_WS

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:16)
GLB [ Weights:4096 (4096) Inputs:64 (64) Outputs:64 (64) ]
|   for M in [0:16)
|     for C in [0:16)
|       for C in [0:4) (Spatial-Y)
|         for M in [0:4) (Spatial-X)
RF [ Weights:1 (1) ]
|           for Q in [0:1)
```

### 4x4_fc2_OS

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for Q in [0:1)
|     for M in [0:2) (Spatial-Y)
RF [ Outputs:5 (5) ]
|       for M in [0:5)
|         for C in [0:64)
```

### 4x4_fc2_WS

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for M in [0:5)
|     for C in [0:16)
|       for C in [0:4) (Spatial-Y)
|         for M in [0:2) (Spatial-X)
RF [ Weights:1 (1) ]
|           for Q in [0:1)
```

### 8x16_conv1_OS

```
DRAM [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
| for Q in [0:1)
GLB [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
|   for M in [0:2)
|     for P in [0:16)
|       for Q in [0:2)
|         for R in [0:3)
|           for M in [0:8) (Spatial-Y)
|             for Q in [0:16) (Spatial-X)
RF [ Outputs:2 (2) ]
|               for P in [0:2)
|                 for S in [0:3)
|                   for C in [0:3)
```

### 8x16_conv2_OS

```
DRAM [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
| for P in [0:8)
GLB [ Weights:4608 (4608) Inputs:1152 (1152) Outputs:1024 (1024) ]
|   for P in [0:2)
|     for S in [0:3)
|       for M in [0:8) (Spatial-Y)
|         for Q in [0:16) (Spatial-X)
RF [ Outputs:4 (4) ]
|           for R in [0:3)
|             for M in [0:4)
|               for C in [0:16)
```

### 8x16_conv3_OS

```
DRAM [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
| for M in [0:4)
GLB [ Weights:4608 (4608) Inputs:3200 (3200) Outputs:1024 (1024) ]
|   for P in [0:2)
|     for R in [0:3)
|       for C in [0:32)
|         for M in [0:8) (Spatial-Y)
|           for Q in [0:8) (Spatial-X)
RF [ Outputs:8 (8) ]
|             for P in [0:4)
|               for S in [0:3)
|                 for M in [0:2)
```

### 8x16_fc1_OS

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:4)
GLB [ Weights:16384 (16384) Inputs:256 (256) Outputs:64 (64) ]
|   for C in [0:16)
|     for M in [0:8) (Spatial-Y)
RF [ Outputs:8 (8) ]
|       for M in [0:8)
|         for C in [0:16)
```

### 8x16_fc1_WS

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:4)
GLB [ Weights:16384 (16384) Inputs:256 (256) Outputs:64 (64) ]
|   for M in [0:4)
|     for C in [0:32)
|       for C in [0:8) (Spatial-Y)
|         for M in [0:16) (Spatial-X)
RF [ Weights:1 (1) ]
|           for Q in [0:1)
```

### 8x16_fc2_OS

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for Q in [0:1)
|     for M in [0:5) (Spatial-Y)
RF [ Outputs:2 (2) ]
|       for M in [0:2)
|         for C in [0:64)
```

### 8x16_fc2_WS

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for C in [0:8)
|     for C in [0:8) (Spatial-Y)
|       for M in [0:10) (Spatial-X)
RF [ Weights:1 (1) ]
|         for Q in [0:1)
```

### 8x8_conv1_OS

```
DRAM [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
| for Q in [0:2)
GLB [ Weights:432 (432) Inputs:1836 (1836) Outputs:8192 (8192) ]
|   for M in [0:2)
|     for P in [0:16)
|       for S in [0:3)
|         for M in [0:8) (Spatial-Y)
|           for Q in [0:8) (Spatial-X)
RF [ Outputs:4 (4) ]
|             for Q in [0:2)
|               for P in [0:2)
|                 for R in [0:3)
|                   for C in [0:3)
```

### 8x8_conv2_OS

```
DRAM [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
| for Q in [0:2)
GLB [ Weights:4608 (4608) Inputs:2880 (2880) Outputs:4096 (4096) ]
|   for P in [0:4)
|     for M in [0:8) (Spatial-Y)
|       for Q in [0:8) (Spatial-X)
RF [ Outputs:16 (16) ]
|         for P in [0:4)
|           for S in [0:3)
|             for R in [0:3)
|               for M in [0:4)
|                 for C in [0:16)
```

### 8x8_conv3_OS

```
DRAM [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
| for M in [0:4)
GLB [ Weights:4608 (4608) Inputs:3200 (3200) Outputs:1024 (1024) ]
|   for P in [0:2)
|     for R in [0:3)
|       for C in [0:32)
|         for M in [0:8) (Spatial-Y)
|           for Q in [0:8) (Spatial-X)
RF [ Outputs:8 (8) ]
|             for P in [0:4)
|               for S in [0:3)
|                 for M in [0:2)
```

### 8x8_fc1_OS

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:4)
GLB [ Weights:16384 (16384) Inputs:256 (256) Outputs:64 (64) ]
|   for C in [0:16)
|     for M in [0:8) (Spatial-Y)
RF [ Outputs:8 (8) ]
|       for M in [0:8)
|         for C in [0:16)
```

### 8x8_fc1_WS

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:128)
GLB [ Weights:512 (512) Inputs:8 (8) Outputs:64 (64) ]
|   for M in [0:8)
|     for C in [0:8) (Spatial-Y)
|       for M in [0:8) (Spatial-X)
RF [ Weights:1 (1) ]
|         for Q in [0:1)
```

### 8x8_fc2_OS

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for Q in [0:1)
|     for M in [0:5) (Spatial-Y)
RF [ Outputs:2 (2) ]
|       for M in [0:2)
|         for C in [0:64)
```

### 8x8_fc2_WS

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for M in [0:2)
|     for C in [0:8)
|       for C in [0:8) (Spatial-Y)
|         for M in [0:5) (Spatial-X)
RF [ Weights:1 (1) ]
|           for Q in [0:1)
```
