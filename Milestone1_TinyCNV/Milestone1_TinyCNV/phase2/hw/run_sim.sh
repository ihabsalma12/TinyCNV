#!/usr/bin/env bash
# Pack an export, build the Verilator testbench and run every golden image.
#   ./run_sim.sh ../export            # real QAT export
#   ./run_sim.sh ../export_example_random
#   ZG=1 ./run_sim.sh ../export       # Track A zero-gating build
# Writes zstats_ZG<ZG>.txt (raw ZSTAT lines) and zstats_ZG<ZG>.json (summed counters).
# Needs: python3 (numpy, torch for int_ref helpers), verilator >= 5.0
set -euo pipefail
cd "$(dirname "$0")"
EXPORT=${1:-../export_example_random}
ZG=${ZG:-0}
python3 scripts/pack_mem.py --export "$EXPORT" --out mem > /dev/null
# GNU Make cannot build in a path containing spaces, so build outside the project folder.
OBJ="${TMPDIR:-/tmp}"; OBJ="${OBJ%/}/tinycnv_obj_$(id -u)"
case "$OBJ" in *" "*) OBJ="/tmp/tinycnv_obj_$(id -u)";; esac
rm -rf "$OBJ"
verilator --binary --timing -j 0 --Mdir "$OBJ" -Wno-fatal -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNUSEDSIGNAL \
  -Wno-UNUSEDPARAM -Wno-TIMESCALEMOD -Wno-INITIALDLY -Irtl --top-module tb_tinycnv \
  -DZG=1\'b${ZG} '-DMEMDIR="mem"' \
  rtl/pe.sv rtl/pe_array.sv rtl/requant.sv rtl/mems.sv rtl/zg_stats.sv rtl/tinycnv_top.sv tb/tb_tinycnv.sv -o vsim > build.log 2>&1 \
  || { echo "build failed, see build.log"; exit 1; }
pass=0; fail=0
ZLOG="zstats_ZG${ZG}.txt"; : > "$ZLOG"
for d in "$EXPORT"/golden/img*; do
  out=$("$OBJ/vsim" +IMG="$d")
  grep ZSTAT <<< "$out" >> "$ZLOG" || true
  line=$(grep RESULT <<< "$out")
  echo "$line"
  if [[ "$line" == *" PASS "* ]]; then pass=$((pass+1)); else fail=$((fail+1)); fi
done
echo "SUMMARY: $pass passed, $fail failed (ZERO_GATE=$ZG)"
"$OBJ/vsim" +IMG="$(ls -d "$EXPORT"/golden/img* | head -1)" | grep -E "^cycles:"
# zero-operand counters (rtl/zg_stats.sv) checked against the golden data, then summed
python3 scripts/zero_stats.py --export "$EXPORT" --log "$ZLOG" --zg "$ZG" --json "zstats_ZG${ZG}.json"
