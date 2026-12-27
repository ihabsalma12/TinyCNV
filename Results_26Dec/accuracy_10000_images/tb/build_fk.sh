set -e; S=/fk/vivado/sim_match_hls/src; mkdir -p /b/fk/rtl /b/fk/mem /b/fk/obj; cp $S/mem/* /b/fk/mem/; t0=$(date +%s)
for f in $S/*.v $S/*.sv; do b=$(basename $f); sed 's#E:/fk/vivado/sim_match_hls/src/mem#/b/fk/mem#g' "$f" > /b/fk/rtl/$b; done
cd /b/fk/rtl
# The two changes the earlier simulation also made: FINN's own model of the multipliers in place of AMD's DSP cells, and one function moved.
for f in MVAU_rtl*_wrapper.v; do case $f in *memstream*) ;; *) grep -q '`ifdef FINN_SIMULATION' $f; sed -i 's/`ifdef FINN_SIMULATION/`ifndef FINN_USE_DSP_CELLS/' $f;; esac; done
python3 - <<'P'
s=open("add_multi.sv",encoding="utf-8").read().replace("\r\n","\n")
a,b=s.index("\t\ttypedef int unsigned  leaf_load_t"),s.index("\t\tlocalparam leaf_load_t   LEAF_LOAD"); f,s=s[a:b],s[:a]+s[b:]
k=s.index("\tuwire [SUM_WIDTH-1:0]  sum0;"); open("add_multi.sv","w",encoding="utf-8",newline="\n").write(s[:k]+f+s[k:])
P
verilator --cc --exe --build -j 5 -O3 --x-assign fast --x-initial fast --no-timing -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN --top-module finn_design_wrapper --Mdir /b/fk/obj -CFLAGS -O2 \
  --output-split 3000 --output-split-cfuncs 300 mvu_pkg.sv swg_pkg.sv thresholding_pkg.sv $(ls *.sv *.v | grep -v _pkg.sv) /work/accuracy_10k/tb/finn_many.cpp -o vsim > /out/logs/build_fk.log 2>&1 || { grep -E '%Error|error' /out/logs/build_fk.log | head -20; tail -5 /out/logs/build_fk.log; exit 1; }
echo "fk build $(( $(date +%s)-t0 )) s; HLS files used: $(ls /b/fk/rtl | grep -c _hls_)"; t0=$(date +%s); /b/fk/obj/vsim /work/accuracy_10k/vec 0 24; echo "fk 24 images $(( $(date +%s)-t0 )) s"
