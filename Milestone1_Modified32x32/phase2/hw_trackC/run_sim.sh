#!/usr/bin/env bash
# Track C: pack an export, build the Verilator testbench and run every golden image.
#   ./run_sim.sh ../export                 # packed array: two MACs per DSP48E2 (default)
#   PACK=0 ./run_sim.sh ../export          # baseline array: one MAC per DSP48E2
#   ZG=1 ./run_sim.sh ../export            # with Track A zero-gating
#   K=19 ./run_sim.sh ../export            # other low-field width (see scripts/guard_bits.py)
# Writes zstats_P<PACK>_ZG<ZG>.txt / .json (zero-operand counters).
# Needs: python3 with numpy, verilator >= 5.0
set -euo pipefail
cd "$(dirname "$0")"
EXPORT=${1:-../export}
ZG=${ZG:-0}
PACK=${PACK:-1}
K=${K:-21}
python3 scripts/pack_mem.py --export "$EXPORT" --out mem > /dev/null
GUARD=""; [ "$PACK" = "0" ] && GUARD="--info-only"
python3 scripts/guard_bits.py --export "$EXPORT" --k "$K" $GUARD | tail -1
PACKDEF=""; [ "$PACK" = "1" ] && PACKDEF="-DPACK"
# GNU Make cannot build in a path containing spaces, so build outside the project folder.
OBJ="${TMPDIR:-/tmp}"; OBJ="${OBJ%/}/tinycnv_tc_obj_$(id -u)"
case "$OBJ" in *" "*) OBJ="/tmp/tinycnv_tc_obj_$(id -u)";; esac
rm -rf "$OBJ"
verilator --binary --timing -j 0 --Mdir "$OBJ" -Wno-fatal -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNUSEDSIGNAL \
  -Wno-UNUSEDPARAM -Wno-TIMESCALEMOD -Wno-INITIALDLY -Irtl --top-module tb_tinycnv \
  -DZG=1\'b${ZG} -DPACKV=1\'b${PACK} -DPACKK=${K} $PACKDEF '-DMEMDIR="mem"' \
  rtl/pe.sv rtl/pe_array.sv rtl/pe_pair.sv rtl/pe_array_packed.sv rtl/requant.sv rtl/mems.sv rtl/zg_stats.sv \
  rtl/tinycnv_top.sv tb/tb_tinycnv.sv -o vsim > build.log 2>&1 \
  || { echo "build failed, see build.log"; exit 1; }
pass=0; fail=0
ZLOG="zstats_P${PACK}_ZG${ZG}.txt"; : > "$ZLOG"
for d in "$EXPORT"/golden/img*; do
  out=$("$OBJ/vsim" +IMG="$d")
  grep ZSTAT <<< "$out" >> "$ZLOG" || true
  line=$(grep RESULT <<< "$out")
  echo "$line"
  if [[ "$line" == *" PASS "* ]]; then pass=$((pass+1)); else fail=$((fail+1)); fi
done
echo "SUMMARY: $pass passed, $fail failed (DSP_PACK=$PACK, K=$K, ZERO_GATE=$ZG)"
"$OBJ/vsim" +IMG="$(ls -d "$EXPORT"/golden/img* | head -1)" | grep -E "^cycles:"
python3 scripts/zero_stats.py --export "$EXPORT" --log "$ZLOG" --zg "$ZG" --json "zstats_P${PACK}_ZG${ZG}.json" | head -1
