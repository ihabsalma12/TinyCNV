#!/bin/bash
# Runs a script of this folder inside the slim FINN container. Usage: scripts/run.sh 02_streamline_check.py [args]
# Everything outside finn/ is mounted read-only.
here="$(cd "$(dirname "$0")/.." && (pwd -W 2>/dev/null || pwd))"; root="$(dirname "$here")"
export MSYS_NO_PATHCONV=1
exec docker run --rm -v "$root:/work:ro" -v "$here:/work/finn" -v finn_build:/tmp/finn_build \
  -e PYTHONDONTWRITEBYTECODE=1 -w /work/finn/scripts finn-slim:893210c python "$@"
