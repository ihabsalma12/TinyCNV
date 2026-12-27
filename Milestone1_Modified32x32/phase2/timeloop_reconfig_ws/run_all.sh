#!/usr/bin/env bash
# Needs timeloop-mapper v3.0.3 on the PATH. SIGINT makes the mapper stop and write its best mapping so far.
cd "$(dirname "$0")"
for f in ${@:-configs/*.yaml}; do n=$(basename $f .yaml); mkdir -p out/$n
  (cd out/$n && timeout -s INT ${LIMIT:-900} timeloop-mapper ../../configs/$n.yaml > mapper.log 2>&1); echo "done $n"; done
