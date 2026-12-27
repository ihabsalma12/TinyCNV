#!/usr/bin/env bash
# Runs timeloop-mapper on every configuration; outputs in out/<name>/
set -e
cd "$(dirname "$0")"
# Each search is stopped with SIGINT (the mapper then writes its best mapping) once its log,
# which only grows when the mapper finds a better mapping, has not changed for STALL seconds.
STALL=${STALL:-240}
run() {
  [ -f out/$1/timeloop-mapper.stats.txt ] && return
  mkdir -p out/$1 && cd out/$1
  timeloop-mapper ../../configs/$1.yaml > mapper.log 2>&1 & pid=$!
  while kill -0 $pid 2>/dev/null; do
    sleep 10
    age=$(( $(date +%s) - $(stat -c %Y mapper.log 2>/dev/null || stat -f %m mapper.log) ))
    if [ $age -gt $STALL ]; then kill -INT $pid; echo "$1: no improvement for ${STALL}s, stopped" >> mapper.log; fi
  done
  wait $pid || true
  cd ../..; echo done $1
}
run conv1
run conv2
run conv3
run fc1_64
run fc1_1024
run fc2_10
run fc2_320
