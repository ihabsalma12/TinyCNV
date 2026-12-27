# Per-layer dataflow study: WS, OS, OSrtl, RS on the 8x8 array (Timeloop, EDP objective)

Energies: Assignment #1 Part 4 (DRAM 200, GLB 20, RF 1.5 pJ/word, MAC 1.0 pJ). RF 16 words/PE (OSrtl: 1). GLB 32,768 words. 32-bit words.

## Per layer

| Layer | Dataflow | PEs used | Cycles | Energy (µJ) | pJ/MAC | DRAM | GLB | RF | EDP (µJ·cycle) | RF words/PE | On-chip kbit (W4A4) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| conv1 | OSrtl | 64 | 6,912 | 8.419 | 19.03 | 9.17 | 5.92 | 2.94 | 58,194 | 1 | 28,770 |
| conv1 | OS | 64 | 6,912 | 8.419 | 19.03 | 9.17 | 5.92 | 2.94 | 58,194 | 4 | 28,770 |
| conv1 | WS | 24 | 18,432 | 11.926 | 26.96 | 9.17 | 15.29 | 1.50 | 219,829 | 9 | 10,923 |
| conv1 | RS | 24 | 18,432 | 9.015 | 20.38 | 9.17 | 3.63 | 6.58 | 166,168 | 14 | 31,942 |
| conv2 | OSrtl | 64 | 18,432 | 14.561 | 12.34 | 3.05 | 5.30 | 2.99 | 268,389 | 1 | 76,716 |
| conv2 | OS | 64 | 18,432 | 14.561 | 12.34 | 3.05 | 5.30 | 2.99 | 268,389 | 16 | 76,716 |
| conv2 | WS | 64 | 18,432 | 15.524 | 13.16 | 3.05 | 7.61 | 1.51 | 286,145 | 9 | 14,559 |
| conv2 | RS | 48 | 24,576 | 16.072 | 13.62 | 3.15 | 2.57 | 6.91 | 394,990 | 16 | 92,750 |
| conv3 | OSrtl | 64 | 18,432 | 16.271 | 13.79 | 4.36 | 5.44 | 2.99 | 299,904 | 1 | 76,764 |
| conv3 | OS | 64 | 18,432 | 16.271 | 13.79 | 4.36 | 5.44 | 2.99 | 299,904 | 8 | 76,764 |
| conv3 | WS | 64 | 18,432 | 17.689 | 15.00 | 4.36 | 8.11 | 1.52 | 326,045 | 9 | 14,849 |
| conv3 | RS | 48 | 24,576 | 17.766 | 15.06 | 4.36 | 2.75 | 6.95 | 436,614 | 16 | 94,430 |
| fc1 | OSrtl | 8 | 8,192 | 16.394 | 250.15 | 203.32 | 42.83 | 3.00 | 134,299 | 1 | 4,755 |
| fc1 | OS | 8 | 8,192 | 16.394 | 250.15 | 203.32 | 42.83 | 3.00 | 134,299 | 8 | 4,755 |
| fc1 | WS | 64 | 1,024 | 16.719 | 255.11 | 203.32 | 47.79 | 3.00 | 17,120 | 1 | 1,608 |
| fc2 | OSrtl | 5 | 128 | 0.175 | 273.41 | 223.12 | 46.31 | 2.98 | 22 | 1 | 47 |
| fc2 | OS | 5 | 128 | 0.175 | 273.41 | 223.12 | 46.31 | 2.98 | 22 | 2 | 47 |
| fc2 | WS | 40 | 16 | 0.178 | 277.81 | 223.12 | 50.69 | 3.00 | 3 | 1 | 16 |

## Best dataflow per layer

| Layer | Lowest energy | Lowest cycles | Lowest EDP | EDP of OSrtl ÷ best |
| --- | --- | --- | --- | ---: |
| conv1 | OSrtl (8.42 µJ) | OSrtl (6,912) | OSrtl | 1.00× |
| conv2 | OSrtl (14.56 µJ) | OSrtl (18,432) | OSrtl | 1.00× |
| conv3 | OSrtl (16.27 µJ) | OSrtl (18,432) | OSrtl | 1.00× |
| fc1 | OSrtl (16.39 µJ) | WS (1,024) | WS | 7.84× |
| fc2 | OSrtl (0.17 µJ) | WS (16) | WS | 7.87× |

## Whole network (sum over the five layers)

| Plan | Dataflow per layer (conv1, conv2, conv3, fc1, fc2) | Cycles | Energy (µJ) | EDP (µJ·cycle) | Cycles vs all-OSrtl | Energy vs all-OSrtl |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| all OSrtl | OSrtl, OSrtl, OSrtl, OSrtl, OSrtl | 52,096 | 55.82 | 2,907,996 | 1.000 | 1.000 |
| all OS | OS, OS, OS, OS, OS | 52,096 | 55.82 | 2,907,996 | 1.000 | 1.000 |
| all WS | WS, WS, WS, WS, WS | 56,336 | 62.04 | 3,494,908 | 1.081 | 1.111 |
| OS convs + WS FCs | OS, OS, OS, WS, WS | 44,816 | 56.15 | 2,516,328 | 0.860 | 1.006 |
| OSrtl convs + WS FCs | OSrtl, OSrtl, OSrtl, WS, WS | 44,816 | 56.15 | 2,516,328 | 0.860 | 1.006 |
| hybrid (min energy per layer) | OSrtl, OSrtl, OSrtl, OSrtl, OSrtl | 52,096 | 55.82 | 2,907,996 | 1.000 | 1.000 |
| hybrid (min edp per layer) | OSrtl, OSrtl, OSrtl, WS, WS | 44,816 | 56.15 | 2,516,328 | 0.860 | 1.006 |

## Hardware each dataflow needs

| Dataflow | Datapaths | RF storage used (max over layers) |
| --- | --- | ---: |
| OSrtl | row broadcast of weights, column broadcast of inputs, 1 psum register per PE (the built RTL) | 1 words/PE = 2,048 bits |
| OS | as OSrtl, plus a multi-word psum RF per PE | 16 words/PE = 32,768 bits |
| WS | weight RF per PE filled once, input broadcast along rows, psum reduction chain down each column | 9 words/PE = 18,432 bits |
| RS | RF for weights + inputs + psums per PE, diagonal input multicast, psum chain up the filter-row (R) axis | 16 words/PE = 32,768 bits |

## Search-quality checks

| Run | Check | Values | OK |
| --- | --- | --- | --- |
| conv1_OS | DRAM at compulsory minimum | 9.17 vs 9.17 pJ/MAC | yes |
| conv1_OSrtl | DRAM at compulsory minimum | 9.17 vs 9.17 pJ/MAC | yes |
| conv1_RS | DRAM at compulsory minimum | 9.17 vs 9.17 pJ/MAC | yes |
| conv1_WS | DRAM at compulsory minimum | 9.17 vs 9.17 pJ/MAC | yes |
| conv2_OS | DRAM at compulsory minimum | 3.05 vs 3.05 pJ/MAC | yes |
| conv2_OSrtl | DRAM at compulsory minimum | 3.05 vs 3.05 pJ/MAC | yes |
| conv2_RS | DRAM at compulsory minimum | 3.15 vs 3.05 pJ/MAC | **NO** |
| conv2_WS | DRAM at compulsory minimum | 3.05 vs 3.05 pJ/MAC | yes |
| conv3_OS | DRAM at compulsory minimum | 4.36 vs 4.36 pJ/MAC | yes |
| conv3_OSrtl | DRAM at compulsory minimum | 4.36 vs 4.36 pJ/MAC | yes |
| conv3_RS | DRAM at compulsory minimum | 4.36 vs 4.36 pJ/MAC | yes |
| conv3_WS | DRAM at compulsory minimum | 4.36 vs 4.36 pJ/MAC | yes |
| fc1_OS | DRAM at compulsory minimum | 203.32 vs 203.32 pJ/MAC | yes |
| fc1_OSrtl | DRAM at compulsory minimum | 203.32 vs 203.32 pJ/MAC | yes |
| fc1_WS | DRAM at compulsory minimum | 203.32 vs 203.32 pJ/MAC | yes |
| fc2_OS | DRAM at compulsory minimum | 223.12 vs 223.12 pJ/MAC | yes |
| fc2_OSrtl | DRAM at compulsory minimum | 223.12 vs 223.12 pJ/MAC | yes |
| fc2_WS | DRAM at compulsory minimum | 223.12 vs 223.12 pJ/MAC | yes |
| conv2_WS | matches ../timeloop 8x8 run | 13.16 vs 13.16 pJ/MAC, 18,432 vs 18,432 cycles | yes |
| conv2_OS | matches ../timeloop 8x8 run | 12.34 vs 12.34 pJ/MAC, 18,432 vs 18,432 cycles | yes |
| conv3_WS | matches ../timeloop 8x8 run | 15.00 vs 15.00 pJ/MAC, 18,432 vs 18,432 cycles | yes |
| conv3_OS | matches ../timeloop 8x8 run | 13.79 vs 13.79 pJ/MAC, 18,432 vs 18,432 cycles | yes |

## Mappings

### conv1_OS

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

### conv1_OSrtl

```
DRAM [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
| for Q in [0:1)
GLB [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
|   for Q in [0:4)
|     for M in [0:2)
|       for P in [0:32)
|         for M in [0:8) (Spatial-Y)
|           for Q in [0:8) (Spatial-X)
RF [ Outputs:1 (1) ]
|             for S in [0:3)
|               for R in [0:3)
|                 for C in [0:3)
```

### conv1_RS

```
DRAM [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
| for Q in [0:8)
GLB [ Weights:432 (432) Inputs:612 (612) Outputs:2048 (2048) ]
|   for P in [0:4)
|     for M in [0:8)
|       for C in [0:3)
|         for S in [0:3)
|           for R in [0:3) (Spatial-Y)
|             for P in [0:8) (Spatial-X)
RF [ Weights:2 (2) Inputs:4 (4) Outputs:8 (8) ]
|               for Q in [0:4)
|                 for M in [0:2)
```

### conv1_WS

```
DRAM [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
| for Q in [0:1)
GLB [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
|   for M in [0:2)
|     for C in [0:3) (Spatial-Y)
|       for M in [0:8) (Spatial-X)
RF [ Weights:9 (9) ]
|         for Q in [0:32)
|           for P in [0:32)
|             for S in [0:3)
|               for R in [0:3)
```

### conv2_OS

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

### conv2_OSrtl

```
DRAM [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
| for Q in [0:1)
GLB [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
|   for Q in [0:2)
|     for M in [0:4)
|       for P in [0:16)
|         for M in [0:8) (Spatial-Y)
|           for Q in [0:8) (Spatial-X)
RF [ Outputs:1 (1) ]
|             for S in [0:3)
|               for R in [0:3)
|                 for C in [0:16)
```

### conv2_RS

```
DRAM [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
| for P in [0:2)
|   for Q in [0:8)
GLB [ Weights:4608 (4608) Inputs:640 (640) Outputs:512 (512) ]
|     for C in [0:4)
|       for M in [0:32)
|         for C in [0:2) (Spatial-Y)
|           for R in [0:3) (Spatial-Y)
|             for P in [0:8) (Spatial-X)
RF [ Weights:6 (6) Inputs:8 (8) Outputs:2 (2) ]
|               for Q in [0:2)
|                 for S in [0:3)
|                   for C in [0:2)
```

### conv2_WS

```
DRAM [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
| for Q in [0:1)
GLB [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
|   for M in [0:4)
|     for C in [0:2)
|       for C in [0:8) (Spatial-Y)
|         for M in [0:8) (Spatial-X)
RF [ Weights:9 (9) ]
|           for Q in [0:16)
|             for P in [0:16)
|               for S in [0:3)
|                 for R in [0:3)
```

### conv3_OS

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

### conv3_OSrtl

```
DRAM [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
| for Q in [0:1)
GLB [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
|   for P in [0:8)
|     for M in [0:8)
|       for M in [0:8) (Spatial-Y)
|         for Q in [0:8) (Spatial-X)
RF [ Outputs:1 (1) ]
|           for S in [0:3)
|             for R in [0:3)
|               for C in [0:32)
```

### conv3_RS

```
DRAM [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
| for Q in [0:4)
GLB [ Weights:18432 (18432) Inputs:1280 (1280) Outputs:1024 (1024) ]
|   for C in [0:8)
|     for M in [0:64)
|       for C in [0:2) (Spatial-Y)
|         for R in [0:3) (Spatial-Y)
|           for P in [0:8) (Spatial-X)
RF [ Weights:6 (6) Inputs:8 (8) Outputs:2 (2) ]
|             for Q in [0:2)
|               for S in [0:3)
|                 for C in [0:2)
```

### conv3_WS

```
DRAM [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
| for Q in [0:1)
GLB [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
|   for M in [0:8)
|     for C in [0:4)
|       for C in [0:8) (Spatial-Y)
|         for M in [0:8) (Spatial-X)
RF [ Weights:9 (9) ]
|           for Q in [0:8)
|             for P in [0:8)
|               for S in [0:3)
|                 for R in [0:3)
```

### fc1_OS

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

### fc1_OSrtl

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for M in [0:8)
GLB [ Weights:8192 (8192) Inputs:1024 (1024) Outputs:8 (8) ]
|   for Q in [0:1)
|     for M in [0:8) (Spatial-Y)
RF [ Outputs:1 (1) ]
|       for C in [0:1024)
```

### fc1_WS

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

### fc2_OS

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

### fc2_OSrtl

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for M in [0:2)
|     for M in [0:5) (Spatial-Y)
RF [ Outputs:1 (1) ]
|       for C in [0:64)
```

### fc2_WS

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
