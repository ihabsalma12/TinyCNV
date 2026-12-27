# usage: build_rc.sh core|axis
set -e; k=$1; cd /work/windows/phase2/hw_reconfig; O=/b/rc_$k; rm -rf $O; mkdir -p $O; t0=$(date +%s); V=/work/accuracy_10k
R="rtl/rc_pe.sv rtl/rc_pe_pair.sv rtl/rc_array.sv rtl/rc_top.sv"
if [ $k = core ]; then T=tb_rc_stage4; R="$R $V/tb/tb_rc_stage4.sv"; else T=tb_axis_many; R="$R rtl/rc_axis_top.sv $V/tb/tb_axis_many.sv"; fi
verilator --binary --timing -j 5 --Mdir $O -O3 --x-assign fast --x-initial fast -MAKEFLAGS "OPT_FAST=-O2 OPT_SLOW=-O0 OPT_GLOBAL=-O1" \
  -Wno-fatal -Wno-lint -Wno-style -Wno-TIMESCALEMOD -Wno-INITIALDLY -Wno-BLKSEQ '-DMDIR="/work/windows/phase2/hw_reconfig/vivado/mem"' \
  --top-module $T $R -o vsim > /out/logs/build_rc_$k.log 2>&1 || { grep -A4 %Error /out/logs/build_rc_$k.log | head -20; exit 1; }
echo "$k build $(( $(date +%s)-t0 )) s"; t0=$(date +%s); $O/vsim +VEC=$V/vec +START=100 +COUNT=48 | grep -v '^- '; echo "$k 48 images $(( $(date +%s)-t0 )) s"
echo "with one deliberate error in image 5 (must show 1 mismatch):"; $O/vsim +VEC=$V/vec_bad +START=0 +COUNT=48 | grep -v '^- '
