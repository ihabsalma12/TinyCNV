#!/usr/bin/env bash
# Step C7: SAIF-based power for one routed build, on a Linux host with Vivado (xsim included).
#   bash vivado/run_power.sh <PACK 0|1> <ZG 0|1> <period_ns> [NIMG, default 4] [export dir]
# Gate-level simulation is slow (about 66,500 cycles per image on the full netlist): start with 4 images,
# use 16 if time allows; report the number of images with the result.
# Needs vivado/out_P<PACK>_ZG<ZG>_T<period>/routed.dcp from run_vivado.tcl (step C6) with WNS >= 0,
# built at the SAME period (SAIF toggle rates are per nanosecond).
#   1. write the post-route functional netlist         (write_funcsim.tcl)
#   2. simulate it in xsim on NIMG real images, dump SAIF (tb/tb_power.sv, port-only testbench)
#   3. report_power with that SAIF                       (power_saif.tcl)
#   4. energy per image = power x window time / NIMG     (window includes the image load)
set -euo pipefail
cd "$(dirname "$0")/.."
PACK=${1:?PACK}; ZG=${2:?ZG}; PERIOD=${3:?period_ns}; NIMG=${4:-4}; EXPORT=${5:-../export}
OUT="vivado/out_P${PACK}_ZG${ZG}_T${PERIOD}"
[ -f "$OUT/routed.dcp" ] || { echo "no $OUT/routed.dcp: run run_vivado.tcl for this build first"; exit 1; }
: "${XILINX_VIVADO:?source the Vivado settings64.sh first}"
GOLDEN="$(cd "$EXPORT" && pwd)/golden"

vivado -mode batch -nojournal -log "$OUT/write_funcsim.log" -source vivado/write_funcsim.tcl -tclargs "$OUT" | grep FUNCSIM_WRITTEN

SIM="$OUT/xsim"; mkdir -p "$SIM"
(
  cd "$SIM"
  xvlog "$XILINX_VIVADO/data/verilog/src/glbl.v" > /dev/null
  xvlog ../funcsim.v > xvlog_netlist.log
  xvlog -sv -d NETLIST ../../../tb/tb_power.sv > xvlog_tb.log
  xelab -L unisims_ver -L secureip --timescale 1ns/1ps --generic_top "PERIOD_NS=${PERIOD}" \
        -s tbp work.tb_power work.glbl > xelab.log
  cat > saif.tcl <<'EOF'
open_saif activity.saif
log_saif [get_objects -r /tb_power/dut/*]
run all
close_saif
quit
EOF
  xsim tbp -tclbatch saif.tcl -testplusarg "GOLDEN=${GOLDEN}" -testplusarg "NIMG=${NIMG}" | tee xsim.out | grep -E "POWER_TB_SUMMARY|MISMATCH"
)
grep -q "bad=0" "$SIM/xsim.out" || { echo "netlist simulation predicted a wrong class: do not use this SAIF"; exit 1; }

vivado -mode batch -nojournal -log "$OUT/power_saif.log" -source vivado/power_saif.tcl \
  -tclargs "$OUT" "$SIM/activity.saif" | grep POWER_SUMMARY | tee "$OUT/power_summary.txt"

python3 - "$SIM/xsim.out" "$OUT/power_summary.txt" "$PERIOD" "$NIMG" <<'EOF'
import re, sys
sim, pw, period, nimg = open(sys.argv[1]).read(), open(sys.argv[2]).read(), float(sys.argv[3]), int(sys.argv[4])
win = int(re.search(r"window_cycles=(\d+)", sim).group(1))
tot = re.search(r"total_w=([0-9.]+)", pw); dyn = re.search(r"dynamic_w=([0-9.]+)", pw)
t_img = win * period * 1e-9 / nimg              # seconds per image, load included
t_inf = 63390 * period * 1e-9                     # inference only (cycles from the RTL)
print(f"ENERGY window={win} cycles for {nimg} images -> {t_img*1e6:.2f} us/image incl. load, "
      f"{t_inf*1e6:.2f} us inference latency")
for name, m in (("total", tot), ("dynamic", dyn)):
    if m:
        p = float(m.group(1))
        print(f"ENERGY {name}: {p:.4f} W x {t_img*1e6:.2f} us = {p*t_img*1e6:.2f} uJ/image")
EOF
