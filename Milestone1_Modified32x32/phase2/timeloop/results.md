# Timeloop Step 2.1 results (timeloop-mapper, EDP objective)

| Run | Cycles | Util. | Energy (µJ) | pJ/MAC | DRAM pJ/MAC | GLB pJ/MAC | RF pJ/MAC | GLB accesses | RF accesses | On-chip kbit (W4A4) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| conv2_OS_4x4 | 73,728 | 1.00 | 20.46 | 17.34 | 3.05 | 10.30 | 2.99 | 607,808 | 2,351,104 | 77,896 |
| conv2_OS_8x8 | 18,432 | 1.00 | 14.56 | 12.34 | 3.05 | 5.30 | 2.99 | 312,896 | 2,351,104 | 76,716 |
| conv2_OSrtl_8x8 | 18,432 | 1.00 | 14.56 | 12.34 | 3.05 | 5.30 | 2.99 | 312,896 | 2,351,104 | 76,716 |
| conv2_WS_4x4 | 73,728 | 1.00 | 24.37 | 20.66 | 3.05 | 15.11 | 1.51 | 890,944 | 1,184,256 | 24,586 |
| conv2_WS_8x8 | 18,432 | 1.00 | 15.52 | 13.16 | 3.05 | 7.61 | 1.51 | 448,576 | 1,184,256 | 14,559 |
| conv3_OS_4x4 | 73,728 | 1.00 | 22.17 | 18.79 | 4.36 | 10.44 | 2.99 | 615,552 | 2,355,200 | 77,943 |
| conv3_OS_8x8 | 18,432 | 1.00 | 16.27 | 13.79 | 4.36 | 5.44 | 2.99 | 320,640 | 2,355,200 | 76,764 |
| conv3_OSrtl_8x8 | 18,432 | 1.00 | 16.27 | 13.79 | 4.36 | 5.44 | 2.99 | 320,640 | 2,355,200 | 76,764 |
| conv3_WS_4x4 | 73,728 | 1.00 | 26.54 | 22.50 | 4.36 | 15.61 | 1.52 | 920,704 | 1,198,080 | 24,876 |
| conv3_WS_8x8 | 18,432 | 1.00 | 17.69 | 15.00 | 4.36 | 8.11 | 1.52 | 478,336 | 1,198,080 | 14,849 |

## conv2_OS_4x4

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

## conv2_OS_8x8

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

## conv2_OSrtl_8x8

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

## conv2_WS_4x4

```
DRAM [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
| for Q in [0:1)
GLB [ Weights:4608 (4608) Inputs:5184 (5184) Outputs:8192 (8192) ]
|   for M in [0:8)
|     for C in [0:4)
|       for C in [0:4) (Spatial-Y)
|         for M in [0:4) (Spatial-X)
RF [ Weights:9 (9) ]
|           for Q in [0:16)
|             for P in [0:16)
|               for S in [0:3)
|                 for R in [0:3)
```

## conv2_WS_8x8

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

## conv3_OS_4x4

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

## conv3_OS_8x8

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

## conv3_OSrtl_8x8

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

## conv3_WS_4x4

```
DRAM [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
| for Q in [0:1)
GLB [ Weights:18432 (18432) Inputs:3200 (3200) Outputs:4096 (4096) ]
|   for M in [0:16)
|     for C in [0:8)
|       for C in [0:4) (Spatial-Y)
|         for M in [0:4) (Spatial-X)
RF [ Weights:9 (9) ]
|           for Q in [0:8)
|             for P in [0:8)
|               for S in [0:3)
|                 for R in [0:3)
```

## conv3_WS_8x8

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
