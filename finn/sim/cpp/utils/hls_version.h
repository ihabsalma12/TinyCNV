// Stand-in: 0 makes FINN's headers skip the floating-point include, which this design does not use.
#pragma once
#define XILINX_HLS_VERSION_RELEASE 0
// Vitis has a built-in 16-bit float type "half". No layer here uses it; this only lets the headers parse.
struct half { unsigned short bits; };
