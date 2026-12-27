#!/bin/bash
# Step 5b: simulate the whole design with Verilator. Usage: scripts/05_sim.sh <option> [images]
here="$(cd "$(dirname "$0")/.." && (pwd -W 2>/dev/null || pwd))"; export MSYS_NO_PATHCONV=1
opt=$1; n=${2:-16}
bash "$here/scripts/run.sh" 05_sim_prepare.py "$opt" || exit 1
docker run --rm -v "$here:/work/finn" -w /work/finn/build/$opt/sim --entrypoint bash verilator/verilator:v5.054 -c "
  R=rtl; mkdir -p /tmp/o; t0=\$(date +%s)
  verilator --cc --exe --build -j 4 -O3 --x-assign fast --x-initial fast --no-timing -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN \
    --top-module finn_design_wrapper --Mdir /tmp/o -CFLAGS -O1 --output-split 3000 --output-split-cfuncs 300 \
    \$R/mvu_pkg.sv \$R/swg_pkg.sv \$R/thresholding_pkg.sv \$(ls \$R/*.sv \$R/*.v | grep -v _pkg.sv) /work/finn/sim/tb.cpp > verilator.log 2>&1 \
    || { grep -E '%Error|error' verilator.log | head -30; exit 1; }
  echo build_seconds \$((\$(date +%s)-t0))
  /tmp/o/Vfinn_design_wrapper vectors.txt $n 0 & p=\$!; /tmp/o/Vfinn_design_wrapper vectors.txt $n 1 & q=\$!; wait \$p; a=\$?; wait \$q; b=\$?; exit \$((a+b))" | tee "$here/build/$opt/sim/result.txt"
exit ${PIPESTATUS[0]}
