# Power of one routed build from the switching activity (SAIF) of real CIFAR-10 images.
#   vivado -mode batch -source power.tcl -tclargs <out dir> <period_ns>       same period as the build, WNS >= 0
# It simulates the routed netlist with 5 golden images back to back and records only the last two, when the pipeline is full.
source [file join [file dirname [file normalize [info script]]] common.tcl]
lassign $argv build period
if {$period eq ""} { fail "usage: power.tcl <out dir> <period_ns>" }
set build [file normalize $build]
if {![file exists [file join $build routed.dcp]]} { fail "no routed.dcp in $build: run impl.tcl first" }
# FK_PHASE=sim: only the simulation, without the design in memory (needs funcsim.v). FK_PHASE=report: only the timing check
# and the power report, from a finished simulation. Not set: everything in one run.
set phase [expr {[info exists ::env(FK_PHASE)] ? $::env(FK_PHASE) : ""}]
if {$phase ne "sim"} {
open_checkpoint [file join $build routed.dcp]
set wns [get_property SLACK [get_timing_paths -max_paths 1 -setup]]
if {$wns < 0} { fail "this build missed its timing (WNS $wns): use a build that passed" }
}
if {$phase eq "sim" && ![file exists [file join $build funcsim.v]]} { fail "no funcsim.v in $build" }
if {$phase eq ""} { write_verilog -mode funcsim -force [file join $build funcsim.v] }
puts "== simulating the routed netlist with recording, 5 images (can take long, a line appears after each image)"
set dir [file join $build sim_power]
if {$phase eq "report"} {
  if {![regexp -line {^SIM_RESULT\s+OK\M} [slurp [file join $dir xsim.out]]]} { fail "no correct simulation in $dir" }
} elseif {[simulate $dir [list [file join $build funcsim.v]] 5 $period 1 1] eq ""} { fail "wrong logits in the netlist: do not use this power number" }
set saif [file join $dir activity.saif]
if {![file exists $saif]} { fail "no recording in $saif" }
# a recording without any switching (all TC 0) means that nothing was recorded
if {![regexp {\(TC\s+[1-9]} [slurp $saif]]} { puts "WARNING: no switching found in $saif: check nets_matched before you use the number" }
if {$phase eq "sim"} { puts "POWER_SIM_OK"; exit 0 }
read_saif -strip_path tb_finn/dut $saif
set rpt [report_power -return_string]
spit [file join $build power_saif.rpt] $rpt
report_power -hierarchical_depth 3 -file [file join $build power_saif_hier.rpt]
proc grab {rpt pattern} {
  if {[regexp -line $pattern $rpt -> v]} { return [string trim $v] }
  return "n/a"
}
puts "POWER_SUMMARY total_w=[grab $rpt {Total On-Chip Power \(W\)\s*\|\s*([0-9.]+)}]\
 dynamic_w=[grab $rpt {^\|\s*Dynamic \(W\)\s*\|\s*([0-9.]+)}] static_w=[grab $rpt {Device Static \(W\)\s*\|\s*([0-9.]+)}]\
 confidence=[grab $rpt {Confidence Level\s*\|\s*(\w+)}] nets_matched=\{[grab $rpt {Design Nets Matched\s*\|\s*([^|]+)}]\}"
puts "If nets_matched is low, the power number cannot be used."
