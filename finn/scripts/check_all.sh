#!/bin/bash
# Build, package and simulate one or more options at the same time. Usage: scripts/check_all.sh match half quarter
cd "$(dirname "$0")/.." || exit 1
mkdir -p logs
one() {
  bash scripts/run.sh 03_build.py $1 > logs/build_$1.log 2>&1 && bash scripts/run.sh 04_package.py $1 > logs/package_$1.log 2>&1 &&
  { bash scripts/05_sim.sh $1 16 > logs/sim_$1.log 2>&1; a=$?; bash scripts/run.sh 06_hls_cpp_check.py $1 > logs/hls_cpp_$1.log 2>&1; exit $((a+$?)); }
}
for o in "$@"; do (one $o) & pid[$((k++))]=$!; done
r=0; i=0; for o in "$@"; do wait ${pid[$((i++))]}; e=$?; echo "== $o exit $e"; grep -h "FIFO before" logs/build_$o.log; grep -h SIM_RESULT logs/sim_$o.log; grep -hE "OK|FAIL" logs/hls_cpp_$o.log; [ $e = 0 ] || r=1; done
exit $r
