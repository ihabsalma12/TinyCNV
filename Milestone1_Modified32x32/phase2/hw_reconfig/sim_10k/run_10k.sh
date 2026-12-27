#!/usr/bin/env bash
# All 10,000 CIFAR-10 test images through the modified RTL. Needs g++ >= 10 (Linux), python3 with numpy and torch.
#   bash run_10k.sh <cifar-10-batches-py/test_batch>
# sim_10k_harness.tar.xz holds the C++ that Verilator 5.054 generated from ../rtl and ../tb/tb_rc_stage4.sv
# (verilator --cc --exe --main --timing -O3), so Verilator itself is not needed. Rebuild it after any RTL change.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"; T="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; W="$(mktemp -d)"; cd "$W"
tar xJf "$HERE/sim_10k_harness.tar.xz"; bash build.sh
python3 "$HERE/make_vectors_10k.py" "$HERE/../.." "$T" vec
J=${JOBS:-$(nproc)}; N=$(( (10000 + J - 1) / J ))
for ((s = 0; s < 10000; s += N)); do obj/sim +VEC=vec +START=$s +COUNT=$N > log_$s.txt & done; wait
grep -h "STAGE4\|MISMATCH" log_*.txt
cat log_*.txt | awk '/STAGE4/{for(i=2;i<=NF;i++){split($i,a,"=");t[a[1]]+=a[2]}} END{print "TOTAL images="t["images"]" match="t["match"]" logit_mismatch="t["logit_mismatch"]" rtl_correct="t["rtl_correct"]}'
