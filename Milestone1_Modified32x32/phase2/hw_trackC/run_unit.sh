#!/usr/bin/env bash
# Track C unit test: the packed DSP pair (rtl/pe_pair.sv) against two independent accumulators.
#   bash run_unit.sh
# Expect: every CHECK line 0 mismatches, "K=17 ... fails as expected", UNIT SUMMARY ... 0 errors.
set -euo pipefail
cd "$(dirname "$0")"
OBJ="${TMPDIR:-/tmp}"; OBJ="${OBJ%/}/tinycnv_pp_obj_$(id -u)"
case "$OBJ" in *" "*) OBJ="/tmp/tinycnv_pp_obj_$(id -u)";; esac
rm -rf "$OBJ"
verilator --binary --timing -j 0 --Mdir "$OBJ" -Wno-fatal -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNUSEDSIGNAL \
  --top-module tb_pe_pair rtl/pe_pair.sv tb/tb_pe_pair.sv -o vpp > build_unit.log 2>&1 \
  || { echo "build failed, see build_unit.log"; exit 1; }
"$OBJ/vpp" | grep -E "CHECK|MISMATCH|UNIT SUMMARY"
