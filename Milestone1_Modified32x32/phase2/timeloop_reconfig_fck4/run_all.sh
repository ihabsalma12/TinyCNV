#!/usr/bin/env bash
# Needs timeloop-mapper (v3.0.3) on the PATH. Outputs in out/<name>/. All four runs end by themselves.
set -e
cd "$(dirname "$0")"
for n in repro_fc1_64 repro_fc2_10 fc1_256 fc2_40; do
  mkdir -p out/$n; (cd out/$n && timeloop-mapper ../../configs/$n.yaml > mapper.log 2>&1); echo "done $n"
done
