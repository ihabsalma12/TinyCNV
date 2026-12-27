#!/bin/bash
# Step 8: run the Vivado testbench (vivado/tb_finn.sv) in Verilator, so that at least the testbench is known to work.
# Usage: scripts/08_check_testbench.sh <option>     (run 05_sim.sh for that option first)
here="$(cd "$(dirname "$0")/.." && (pwd -W 2>/dev/null || pwd))"; export MSYS_NO_PATHCONV=1
docker run --rm -v "$here:/work/finn:ro" -w /work/finn/build/$1/sim --entrypoint bash verilator/verilator:v5.054 -c "
  R=rtl; mkdir -p /tmp/o; sed 's#@GOLDEN@#/work/finn/vivado/golden#; s/\\\$stop/\\\$display(\"STOP_POINT\")/; s/SAIF = 0/SAIF = 1/' /work/finn/vivado/tb_finn.sv > /tmp/tb_finn.sv
  verilator --binary --timing -j 4 -O3 --x-assign fast --x-initial fast -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN --output-split 3000 --output-split-cfuncs 300 \
    --top-module tb_finn --Mdir /tmp/o -CFLAGS -O1 \$R/mvu_pkg.sv \$R/swg_pkg.sv \$R/thresholding_pkg.sv \$(ls \$R/*.sv \$R/*.v | grep -v _pkg.sv) /tmp/tb_finn.sv > /tmp/log 2>&1 \
    || { grep -E '%Error|error' /tmp/log | head -20; exit 1; }
  /tmp/o/Vtb_finn | grep -v '^- '"
