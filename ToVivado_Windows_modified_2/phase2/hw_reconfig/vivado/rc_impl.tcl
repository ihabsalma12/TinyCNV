# Stage 6: synthesise, place and route the reconfigurable 32x32 core (rc_axis_top) on the spec's
# part, then write utilisation, timing and power reports and one summary line.
#
#   vivado -mode batch -source vivado/rc_impl.tcl -tclargs <mem dir> <period_ns> [threads] [part] [fck] [mult]
#   (normally through:  vivado\run_rc.bat 5.0)
#
# * Part: xczu9eg-ffvb1156-2-e (ZCU102), as the spec recommends for the RTL and FINN tracks.
# * Out of context: the accelerator with its AXI-Stream interface, no I/O buffers or pins, so the counts are the core's.
# * period_ns is chosen: start from a target, then tighten or relax until WNS >= 0; report Fmax only
#   from a run with WNS >= 0 (spec: post-route Fmax with zero negative slack).
# * power_vectorless.rpt has no switching activity, so it is an estimate with low confidence.
set mem    [file normalize [lindex $argv 0]]
set period [lindex $argv 1]
set thr    [expr {[llength $argv] > 2 ? [lindex $argv 2] : 8}]
set part   [expr {[llength $argv] > 3 ? [lindex $argv 3] : "xczu9eg-ffvb1156-2-e"}]
set fck    [expr {[llength $argv] > 4 ? [lindex $argv 4] : 4}]
set mult   [expr {[llength $argv] > 5 ? [lindex $argv 5] : 2}]
if {[llength [get_parts -quiet $part]] == 0} { puts "ERROR: part $part is not installed in this Vivado"; exit 2 }
set here   [file normalize [file dirname [info script]]/..]
set out    [file join $here vivado out_rc_${part}_K${fck}_M${mult}_T${period}]
file mkdir $out
set_param general.maxThreads $thr

foreach f {rc_pe.sv rc_pe_pair.sv rc_array.sv rc_top.sv rc_axis_top.sv} { read_verilog -sv [file join $here rtl $f] }

set xdc [file join $out clock.xdc]
set fh [open $xdc w]; puts $fh "create_clock -name clk -period $period \[get_ports clk\]"; close $fh
read_xdc -mode out_of_context $xdc

set t0 [clock seconds]
synth_design -top rc_axis_top -part $part -mode out_of_context -generic "MDIR=\"$mem\"" -generic FCK=$fck -generic MULT=$mult
report_utilization -file [file join $out utilization_synth.rpt]
write_checkpoint -force [file join $out synth.dcp]
set ndsp [llength [get_cells -quiet -hierarchical -filter {REF_NAME == DSP48E2}]]
puts "SYNTH_DSPS $ndsp"
if {$mult == 2 && $ndsp > 512} {
  puts "ERROR: synthesis used $ndsp DSPs, not 512. Stopped before place and route to save time: send this log."
  exit 3
}
set t1 [clock seconds]
opt_design
place_design
phys_opt_design
route_design
set t2 [clock seconds]

report_utilization                     -file [file join $out utilization.rpt]
report_utilization -hierarchical -hierarchical_depth 3 -file [file join $out utilization_hier.rpt]
report_ram_utilization                 -file [file join $out ram_utilization.rpt]
report_timing_summary                  -file [file join $out timing_summary.rpt]
report_timing -max_paths 20            -file [file join $out timing_paths.rpt]
report_power                           -file [file join $out power_vectorless.rpt]
report_drc                             -file [file join $out drc.rpt]
write_checkpoint -force [file join $out routed.dcp]

proc ucount {rpt name} {
  if {[regexp -line "^\\|\\s*${name}\\*?\\s*\\|\\s*(\[0-9.\]+)" $rpt -> v]} { return $v }
  return "n/a"
}
set u [report_utilization -return_string]
set wns  [get_property SLACK [get_timing_paths -max_paths 1 -setup]]
set whs  [get_property SLACK [get_timing_paths -max_paths 1 -hold]]
set fmax [expr {1000.0 / ($period - $wns)}]
set pw   [report_power -return_string]
set ptot "n/a"; regexp -line {Total On-Chip Power \(W\)\s*\|\s*([0-9.]+)} $pw -> ptot
puts "RC_SUMMARY part=$part fck=$fck mult=$mult period_ns=$period wns_ns=$wns whs_ns=$whs fmax_mhz=[format %.1f $fmax]\
 clb_luts=[ucount $u {CLB LUTs}] lut_as_logic=[ucount $u {LUT as Logic}] lut_as_mem=[ucount $u {LUT as Memory}]\
 clb_regs=[ucount $u {CLB Registers}] bram_tiles=[ucount $u {Block RAM Tile}] dsps=[ucount $u DSPs]\
 power_vectorless_w=$ptot synth_s=[expr {$t1 - $t0}] impl_s=[expr {$t2 - $t1}]"
