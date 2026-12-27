#!/usr/bin/env bash
# Simulate the baseline RTL (../../hw) at another array size, bit-exact against the golden vectors.
#   bash run_size.sh 16 8 ../../export        # ROWS COLS EXPORT
# Works on a temporary copy of hw/ (pack_mem.py rewrites rtl/tinycnv_layers.svh), so the project's
# hw/ folder is never modified. The only change to the copy: the testbench takes ROWS and COLS
# from the command line instead of its fixed 8 x 8. Needs python3 + numpy and Verilator >= 5.
set -euo pipefail
R=$1; C=$2; EXPORT=$(cd "$3" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd); SRC=$(cd "$HERE/../../hw" && pwd)
W=$(mktemp -d /tmp/hwsz.XXXXXX); cp -r "$SRC" "$W/hw"; cp "$SRC/../int_ref.py" "$W/"
cd "$W/hw"; rm -rf mem obj_dir
sed -i.bak 's/  localparam int ROWS = 8, COLS = 8;/  localparam int ROWS = `ROWSV, COLS = `COLSV;/' tb/tb_tinycnv.sv
python3 scripts/pack_mem.py --export "$EXPORT" --rows "$R" --cols "$C" --out mem > /dev/null
verilator --binary --timing -j 0 --Mdir obj -Wno-fatal -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNUSEDSIGNAL \
  -Wno-UNUSEDPARAM -Wno-TIMESCALEMOD -Wno-INITIALDLY -Irtl --top-module tb_tinycnv \
  -DZG=1\'b0 '-DMEMDIR="mem"' -DROWSV=$R -DCOLSV=$C \
  rtl/pe.sv rtl/pe_array.sv rtl/requant.sv rtl/mems.sv rtl/zg_stats.sv rtl/tinycnv_top.sv tb/tb_tinycnv.sv -o vsim > build.log 2>&1 \
  || { echo "build failed: $W/hw/build.log"; exit 1; }
pass=0; fail=0
for d in "$EXPORT"/golden/img*; do
  line=$(obj/vsim +IMG="$d" | grep RESULT)
  if [[ "$line" == *" PASS "* ]]; then pass=$((pass+1)); else fail=$((fail+1)); fi
done
echo "SIZE ${R}x${C}: $pass passed, $fail failed"
obj/vsim +IMG="$(ls -d "$EXPORT"/golden/img* | head -1)" | grep -E "^cycles:"
[ "$fail" -eq 0 ] || obj/vsim +IMG="$(ls -d "$EXPORT"/golden/img* | head -1)" | grep -m3 MISMATCH
