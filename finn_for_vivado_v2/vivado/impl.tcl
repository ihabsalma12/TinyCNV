# Synthesise, place and route the FINN design out of context (no pins), like the custom RTL, then write the reports.
#   vivado -mode batch -source impl.tcl -tclargs <option> <hls|standin> <period_ns> [threads] [part]
# Only a run with wns_ns >= 0 and whs_ns >= 0 counts. If wns_ns < 0, run again with period = 5.0 - wns_ns, rounded up.
source [file join [file dirname [file normalize [info script]]] common.tcl]
lassign $argv opt mode period thr part
if {$period eq ""} { fail "usage: impl.tcl <match|half|quarter> <hls|standin> <period_ns> \[threads\] \[part\]" }
if {$thr  eq ""} { set thr 8 }
if {$part eq ""} { set part xczu9eg-ffvb1156-2-e }
if {[llength [get_parts -quiet $part]] == 0} { fail "part $part is not installed in this Vivado" }
set out [file join $here out_${opt}_${mode}_${part}_T$period]
file mkdir $out
set_param general.maxThreads $thr
# a missing weight file is only a warning in Vivado, but it would make every later number meaningless
set_msg_config -id {Synth 8-4445} -new_severity ERROR

foreach f [prepare_rtl $opt $mode [file join $out src]] {
  if {[string match *.sv $f]} { read_verilog -sv $f } else { read_verilog $f }
}
spit [file join $out clock.xdc] "create_clock -name clk -period $period \[get_ports ap_clk\]\n"
read_xdc -mode out_of_context [file join $out clock.xdc]

set t0 [clock seconds]
synth_design -top finn_design_wrapper -part $part -mode out_of_context
report_utilization -file [file join $out utilization_synth.rpt]
write_checkpoint -force [file join $out synth.dcp]
# FINN's own constraint for the thresholding units, implementation only
read_xdc -ref thresholding [file join [src_dir $opt] xdc thresholding.xdc]
set t1 [clock seconds]
opt_design
place_design
phys_opt_design
route_design
set t2 [clock seconds]

report_utilization                    -file [file join $out utilization.rpt]
report_utilization -hierarchical -hierarchical_depth 3 -file [file join $out utilization_hier.rpt]
report_ram_utilization                -file [file join $out ram_utilization.rpt]
report_timing_summary                 -file [file join $out timing_summary.rpt]
report_timing -max_paths 20           -file [file join $out timing_paths.rpt]
report_power                          -file [file join $out power_vectorless.rpt]
report_drc                            -file [file join $out drc.rpt]
write_checkpoint -force [file join $out routed.dcp]

proc ucount {rpt name} {
  if {[regexp -line "^\\|\\s*${name}\\*?\\s*\\|\\s*(\[0-9.\]+)" $rpt -> v]} { return $v }
  return "n/a"
}
set u    [report_utilization -return_string]
set wns  [get_property SLACK [get_timing_paths -max_paths 1 -setup]]
set whs  [get_property SLACK [get_timing_paths -max_paths 1 -hold]]
puts "FINN_SUMMARY option=$opt hls_blocks=$mode part=$part period_ns=$period wns_ns=$wns whs_ns=$whs\
 fmax_mhz=[format %.1f [expr {1000.0 / ($period - $wns)}]] clb_luts=[ucount $u {CLB LUTs}] lut_as_logic=[ucount $u {LUT as Logic}]\
 lut_as_mem=[ucount $u {LUT as Memory}] clb_regs=[ucount $u {CLB Registers}] bram_tiles=[ucount $u {Block RAM Tile}]\
 dsps=[ucount $u DSPs] synth_s=[expr {$t1 - $t0}] impl_s=[expr {$t2 - $t1}]"
puts [expr {$wns >= 0 && $whs >= 0 ? "TIMING_OK" : "TIMING_FAILED: do not use these numbers as the final result"}]
