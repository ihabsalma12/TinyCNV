#!/usr/bin/env bash
# Track C ablation on a Linux host with Vivado: baseline (1 MAC per DSP) vs packed (2 MACs per DSP),
# each with and without Track A zero-gating, at one clock period you choose.
#   bash vivado/run_ablation.sh ../export 5.0
# Then read the TRACKC_SUMMARY lines and vivado/out_*/ reports. If any WNS < 0, rerun that build
# with a longer period; report Fmax only from runs with WNS >= 0.
# Power for the paper (step C7), per build: bash vivado/run_power.sh <PACK> <ZG> <period_ns>
set -euo pipefail
cd "$(dirname "$0")/.."
EXPORT=${1:?usage: run_ablation.sh <export dir> <period_ns>}
PERIOD=${2:?usage: run_ablation.sh <export dir> <period_ns>}
PART=${3:-xczu9eg-ffvb1156-2-e}
failed=0
python3 scripts/pack_mem.py --export "$EXPORT" --out mem > /dev/null
python3 scripts/guard_bits.py --export "$EXPORT" --k 21 | tail -1
for PACK in 0 1; do
  for ZG in 0 1; do
    vivado -mode batch -nojournal -log "vivado/vivado_P${PACK}_ZG${ZG}.log" \
      -source vivado/run_vivado.tcl -tclargs "$PACK" "$ZG" "$PERIOD" "$PART" > /dev/null || true
    LOG="vivado/vivado_P${PACK}_ZG${ZG}.log"
    grep -h "^TRACKC_SUMMARY" "$LOG" || { echo "== FAILED: PACK=$PACK ZG=$ZG, last 30 lines of $LOG:"; tail -30 "$LOG"; failed=1; }
  done
done
exit $failed
