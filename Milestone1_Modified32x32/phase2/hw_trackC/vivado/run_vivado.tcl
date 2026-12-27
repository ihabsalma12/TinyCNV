# Track C ablation: synthesise, place and route tinycnv_top on the spec's common FPGA part,
# then write utilisation, timing and power reports.
#
#   vivado -mode batch -source vivado/run_vivado.tcl -tclargs <DSP_PACK 0|1> <ZERO_GATE 0|1> <period_ns>
#   (run from phase2/hw_trackC after ./run_sim.sh has written mem/)
#
# * Part: xczu9eg-ffvb1156-2-e (ZCU102), the part the spec recommends for both RTL and FINN.
# * Out-of-context: the accelerator core alone, no I/O buffers, so LUT/FF/BRAM/DSP counts are
#   the core's and the debug ports do not consume pins.
# * period_ns is YOUR choice: start from a target, then tighten or relax until WNS >= 0
#   (spec: report post-route Fmax with zero negative slack).
# * power.rpt written here is VECTORLESS (no activity). For the paper, run vivado/run_power.sh on
#   the routed build: post-route netlist simulation on real images -> SAIF -> vector-based power.
set pack   [lindex $argv 0]
set zg     [lindex $argv 1]
set period [lindex $argv 2]
set part   [expr {[llength $argv] > 3 ? [lindex $argv 3] : "xczu9eg-ffvb1156-2-e"}]
if {[llength [get_parts -quiet $part]] == 0} { puts "ERROR: part $part is not installed in this Vivado"; exit 2 }
set here   [file normalize [file dirname [info script]]/..]
set out    [file join $here vivado out_P${pack}_ZG${zg}_T${period}]
file mkdir $out

foreach f {pe.sv pe_array.sv pe_pair.sv pe_array_packed.sv requant.sv mems.sv tinycnv_top.sv} {
  read_verilog -sv [file join $here rtl $f]
}
set_property include_dirs [list [file join $here rtl]] [current_fileset]

# clock known before synthesis, so synthesis is timing-driven, as for the 32x32 core
set xdc [file join $out clock.xdc]
set fh [open $xdc w]; puts $fh "create_clock -name clk -period $period \[get_ports clk\]"; close $fh
read_xdc -mode out_of_context $xdc

synth_design -top tinycnv_top -part $part -mode out_of_context \
  -generic DSP_PACK=1'b$pack -generic ZERO_GATE=1'b$zg -generic STATS=1'b0 \
  -generic "MEM_DIR=\"[file join $here mem]\""

opt_design
place_design
phys_opt_design
route_design

report_utilization       -file [file join $out utilization.rpt]
report_utilization -hierarchical -file [file join $out utilization_hier.rpt]
report_timing_summary    -file [file join $out timing_summary.rpt]
report_timing -max_paths 10 -file [file join $out timing_paths.rpt]
report_power             -file [file join $out power_vectorless.rpt]
write_checkpoint -force  [file join $out routed.dcp]

# one-line summary for the ablation table
set wns  [get_property SLACK [get_timing_paths -max_paths 1 -setup]]
set fmax [expr {1000.0 / ($period - $wns)}]
set dsp  [llength [get_cells -hier -filter {REF_NAME == DSP48E2}]]
puts "TRACKC_SUMMARY part=$part pack=$pack zg=$zg period_ns=$period wns_ns=$wns fmax_mhz=[format %.1f $fmax] dsp48e2=$dsp"
