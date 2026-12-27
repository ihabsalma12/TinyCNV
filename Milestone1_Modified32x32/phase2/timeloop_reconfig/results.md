# Reconfigurable 32×32 (sub-arrays per layer, pixel-stationary): Timeloop results

Energies: Assignment #1 Part 4. GLB 32,768 words, RF 32 words/PE (chosen), 32-bit words. Neighbour shifting of inputs is not modelled: inputs are multicast from the GLB.

## Per layer

| Run | Sub-arrays | PEs used | Cycles | pJ/MAC | DRAM | GLB | RF | Energy (µJ) | RF words used/PE |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| conv1 | 1 × 32×32 | 1024 | 432 | 16.15 | 9.17 | 1.38 | 4.60 | 7.143 | 19 |
| conv2 | 4 × 16×16 | 1024 | 1,152 | 9.28 | 3.05 | 0.62 | 4.62 | 10.953 | 32 |
| conv3 | 16 × 8×8 | 1024 | 1,152 | 10.92 | 4.36 | 0.88 | 4.68 | 12.881 | 6 |
| fc1_64 | 64 PEs | 64 | 1,024 | 250.21 | 203.32 | 40.64 | 5.25 | 16.398 | 4 |
| fc1_1024 | 1,024 PEs | 1024 | 64 | 250.17 | 203.32 | 40.64 | 5.20 | 16.395 | 3 |
| fc2_10 | 10 PEs | 10 | 64 | 274.41 | 223.12 | 44.31 | 5.98 | 0.176 | 3 |
| fc2_320 | 320 PEs | 320 | 2 | 273.69 | 223.12 | 44.31 | 5.25 | 0.175 | 3 |

## Whole network vs fixed arrays (Timeloop, compute cycles only)

| Design | PEs | Cycles | Speed-up vs 8×8 | Utilisation | Energy (µJ) | Energy vs 8×8 | EDP vs 8×8 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| fixed 8x8, all OS | 64 | 52,096 | 1.00× | 86.0% | 55.82 | 1.000 | 1.000 |
| fixed 16x8, all OS | 128 | 26,048 | 2.00× | 86.0% | 52.23 | 0.936 | 0.468 |
| fixed 32x32, all OS | 1,024 | 9,888 | 5.27× | 28.3% | 48.42 | 0.867 | 0.165 |
| fixed 32x32, OS convs + WS FCs | 1,024 | 7,842 | 6.64× | 35.7% | 48.50 | 0.869 | 0.131 |
| reconfigurable 32×32, practical (FC1 on 64, FC2 on 10 PEs) | 1,024 | 3,824 | 13.62× | 73.2% | 47.55 | 0.852 | 0.063 |
| reconfigurable 32×32, full (FC1 on 1,024, FC2 on 320 PEs) | 1,024 | 2,802 | 18.59× | 100.0% | 47.55 | 0.852 | 0.046 |

## Checks

| Run | Check | Values | OK |
| --- | --- | --- | --- |
| conv1 | DRAM at compulsory minimum | 9.17 vs 9.17 | yes |
| conv2 | DRAM at compulsory minimum | 3.05 vs 3.05 | yes |
| conv3 | DRAM at compulsory minimum | 4.36 vs 4.36 | yes |
| fc1_1024 | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| fc1_64 | DRAM at compulsory minimum | 203.32 vs 203.32 | yes |
| fc2_10 | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| fc2_320 | DRAM at compulsory minimum | 223.12 vs 223.12 | yes |
| conv1 | all 1,024 PEs busy | 1024 | yes |
| conv2 | all 1,024 PEs busy | 1024 | yes |
| conv3 | all 1,024 PEs busy | 1024 | yes |
| fc1_1024 | all 1,024 PEs busy | 1024 | yes |

## Mappings

### conv1

```
DRAM [ Weights:432 (432) Inputs:3468 (3468) Outputs:16384 (16384) ]
| for C in [0:3)
|   for S in [0:3)
GLB [ Weights:48 (48) Inputs:1088 (1088) Outputs:16384 (16384) ]
|     for Q in [0:1)
|       for Q in [0:1)
|         for P in [0:32) (Spatial-Y)
|           for Q in [0:32) (Spatial-X)
RF [ Inputs:3 (3) Outputs:16 (16) ]
|             for R in [0:3)
|               for M in [0:16)
```

### conv2

```
DRAM [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
| for C in [0:2)
|   for S in [0:3)
GLB [ Weights:768 (768) Inputs:2304 (2304) Outputs:8192 (8192) ]
|     for Q in [0:1)
|       for M in [0:4) (Spatial-X)
|         for Q in [0:1)
|           for P in [0:16) (Spatial-Y)
|             for Q in [0:16) (Spatial-X)
RF [ Inputs:24 (24) Outputs:8 (8) ]
|               for R in [0:3)
|                 for M in [0:8)
|                   for C in [0:8)
```

### conv3

```
DRAM [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
| for C in [0:4)
GLB [ Weights:4608 (4608) Inputs:800 (800) Outputs:4096 (4096) ]
|   for S in [0:3)
|     for C in [0:4)
|       for R in [0:3)
|         for M in [0:16) (Spatial-X)
|           for Q in [0:1)
|             for P in [0:8) (Spatial-Y)
|               for Q in [0:8) (Spatial-X)
RF [ Inputs:2 (2) Outputs:4 (4) ]
|                 for M in [0:4)
|                   for C in [0:2)
```

### fc1_1024

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:4)
GLB [ Weights:16384 (16384) Inputs:256 (256) Outputs:64 (64) ]
|   for C in [0:8)
|     for Q in [0:1)
|       for C in [0:32) (Spatial-Y)
|         for M in [0:32) (Spatial-X)
RF [ Inputs:1 (1) Outputs:2 (2) ]
|           for M in [0:2)
```

### fc1_64

```
DRAM [ Weights:65536 (65536) Inputs:1024 (1024) Outputs:64 (64) ]
| for C in [0:8)
GLB [ Weights:8192 (8192) Inputs:128 (128) Outputs:64 (64) ]
|   for C in [0:32)
|     for Q in [0:1)
|       for C in [0:2) (Spatial-Y)
|         for M in [0:32) (Spatial-X)
RF [ Inputs:2 (2) Outputs:2 (2) ]
|           for M in [0:2)
|             for C in [0:2)
```

### fc2_10

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for C in [0:4)
GLB [ Weights:160 (160) Inputs:16 (16) Outputs:10 (10) ]
|   for C in [0:8)
|     for Q in [0:1)
|       for M in [0:10) (Spatial-X)
RF [ Inputs:2 (2) Outputs:1 (1) ]
|         for C in [0:2)
```

### fc2_320

```
DRAM [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
| for Q in [0:1)
GLB [ Weights:640 (640) Inputs:64 (64) Outputs:10 (10) ]
|   for Q in [0:1)
|     for Q in [0:1)
|       for C in [0:32) (Spatial-Y)
|         for M in [0:10) (Spatial-X)
RF [ Inputs:2 (2) Outputs:1 (1) ]
|           for C in [0:2)
```
