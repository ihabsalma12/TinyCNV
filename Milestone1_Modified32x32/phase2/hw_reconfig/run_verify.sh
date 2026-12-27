#!/usr/bin/env bash
# Bit-accurate verification of the modified 32x32 RTL (Verilator 5; tested with 5.020 and 5.054).
# About 12 minutes on 2 cores for everything.
#   bash run_verify.sh          all tests        QUICK=1 bash run_verify.sh     only the 16 golden images
# Do not add --unroll-count 1: in 5.054 it makes even a correct design fail.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"; W="$(mktemp -d)"; V=${VERILATOR:-verilator}
cp -r "$HERE/rtl" "$HERE/tb" "$W/"; cp -r "$HERE/vivado/mem" "$W/mem"; cp -r "$HERE/../export/golden" "$W/golden"
cp -r "$HERE/../dir1_test_export/golden" "$W/golden_dir1"; cd "$W"          # short path without spaces
CORE="rtl/rc_pe.sv rtl/rc_pe_pair.sv rtl/rc_array.sv rtl/rc_top.sv"
build() { d=$1; top=$2; shift 2
  $V --binary --timing -j 0 --Mdir $d -MAKEFLAGS "OPT_FAST=-O0 OPT_SLOW=-O0 OPT_GLOBAL=-O0" -Wno-fatal -Wno-lint -Wno-TIMESCALEMOD \
     -Wno-INITIALDLY -Wno-BLKSEQ --top-module $top "$@" -o vsim > $d.log 2>&1 || { tail -20 $d.log; exit 1; }; }
core() { n=$1; g=$2; shift 2; build o_$n tb_rc_top $CORE tb/tb_rc_top.sv "$@"; o_$n/vsim +GOLDEN=$g > r_$n.txt; }
M='-DMDIR="mem"'; bad=0
want() { if grep -q "$2" r_$1.txt; then echo "ok    $3"; else echo "WRONG $3"; bad=1; fi; }
core golden golden "$M"; grep RESULT r_golden.txt; want golden "STAGE3 16 of 16" "16 golden CIFAR-10 images, 35,978 values each"
if [ -z "$QUICK" ]; then
  build o_axis tb_rc_axis $CORE rtl/rc_axis_top.sv tb/tb_rc_axis.sv "$M"
  for s in 0 50; do o_axis/vsim +GOLDEN=golden +STALL=$s > r_axis$s.txt; grep "AXIS DW" r_axis$s.txt; want axis$s "PASS" "AXI4-Stream, 32 images, $s% random stalls"; done
  python3 "$HERE/scripts/pack_rc.py" --export "$HERE/../dir1_test_export" --out mem_dir1 > /dev/null; python3 "$HERE/scripts/split_fc.py" mem_dir1
  core dir1 golden_dir1 '-DMDIR="mem_dir1"'; want dir1 "STAGE3 16 of 16" "random-weight export with dir = 1 channels (min pooling)"
  for m in 0 1; do core mult$m golden "$M" -GMULT=$m; want mult$m "STAGE3 16 of 16" "other multiplier option MULT=$m"; done
  for m in MUT_BANK MUT_LANE MUT_FMAP MUT_BORROW MUT_NOCUT MUT_NOPAD; do core $m golden "$M" -D$m; want $m "STAGE3 0 of 16" "deliberate fault $m is caught"; done
fi
[ $bad = 0 ] && echo "ALL TESTS AS EXPECTED" || { echo "SOMETHING IS WRONG, see $W"; exit 1; }
