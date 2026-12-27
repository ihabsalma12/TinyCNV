# Power of a finished build from the switching activity (SAIF) of real CIFAR-10 images.
#   vivado -mode batch -source vivado/power.tcl -tclargs <mem dir> <build dir> <period_ns>     (normally: vivado\power.bat 5.0)
# Simulates the routed netlist with 4 reference images and records the time between result 1 and result 3: two images in
# steady state. Then report_power reads that recording. The period must be the one of the build, with WNS >= 0.
lassign $argv mem build period
if {$period eq ""} { puts "ERROR: usage: power.tcl <mem dir> <build dir> <period_ns>"; exit 2 }
set mem    [file normalize $mem]
set build  [file normalize $build]
set here   [file normalize [file dirname [info script]]/..]
set golden [file normalize $here/../export/golden]
if {![file exists [file join $build routed.dcp]]} { puts "ERROR: no routed.dcp in $build: run run_rc.bat first"; exit 2 }
if {![file exists [file join $golden img015 input.mem]]} { puts "ERROR: golden images not found in $golden"; exit 2 }
source [file join $here vivado sim_common.tcl]

# RC_PHASE=sim: only the simulation, without the design in memory (needs funcsim.v). RC_PHASE=report: only the timing check
# and the power report, from a finished simulation. Not set: everything in one run.
set phase [expr {[info exists ::env(RC_PHASE)] ? $::env(RC_PHASE) : ""}]
if {$phase ne "sim"} {
open_checkpoint [file join $build routed.dcp]
set wns [get_property SLACK [get_timing_paths -max_paths 1 -setup]]
if {$wns < 0} { puts "ERROR: this build missed its timing (WNS $wns): use a build that passed"; exit 2 }
}
if {$phase eq "sim" && ![file exists [file join $build funcsim.v]]} { puts "ERROR: no funcsim.v in $build"; exit 2 }
set v [write_netlist $build]
set dir [file join $build sim_power]
file mkdir $dir
set old [pwd]; cd $dir
if {$phase ne "report"} {
make_tb tb_rc_axis.sv tb_local.sv 4 $period 1
compile_netlist $v tb_rc_axis -debug typical
set fh [open saif.tcl w]
puts $fh "run all\nopen_saif activity.saif\nsource [file join $here vivado log_all.tcl]\nlog_blocks /tb_rc_axis/dut\nputs {RECORDING two images}\nrun all\nclose_saif\nquit"
close $fh
file delete activity.saif
set log [run_sim snap -tclbatch saif.tcl]
} else { set fh [open xsim.out r]; set log [read $fh]; close $fh }
cd $old
if {![regexp {POWER_TB_SUMMARY images=(\d+) bad=(\d+) window_cycles=(\d+)} $log -> nimg bad win]} {
  puts "ERROR: the recording did not finish. Send [file join $dir xsim.out]"; exit 1
}
if {$bad != 0} { puts "ERROR: the finished circuit gave a wrong class: do not use a power number from it"; exit 1 }
if {![file exists [file join $dir activity.saif]]} { puts "ERROR: no activity.saif in $dir"; exit 1 }

if {$phase eq "sim"} { puts "POWER_SIM_OK images=$nimg bad=$bad window_cycles=$win"; exit 0 }
read_saif -strip_path tb_rc_axis/dut [file join $dir activity.saif]
set rpt [report_power -return_string]
set fh [open [file join $build power_saif.rpt] w]; puts $fh $rpt; close $fh
report_power -hierarchical_depth 3 -file [file join $build power_saif_hier.rpt]
proc grab {rpt pattern} {
  if {[regexp -line $pattern $rpt -> x]} { return [string trim $x] }
  return "n/a"
}
set total [grab $rpt {Total On-Chip Power \(W\)\s*\|\s*([0-9.]+)}]
set uj "n/a"
if {[string is double -strict $total]} { set uj [format %.1f [expr {$total * $win * $period / $nimg / 1000.0}]] }
puts "POWER_SUMMARY total_w=$total dynamic_w=[grab $rpt {^\|\s*Dynamic \(W\)\s*\|\s*([0-9.]+)}]\
 static_w=[grab $rpt {Device Static \(W\)\s*\|\s*([0-9.]+)}] confidence=[grab $rpt {Confidence Level\s*\|\s*(\w+)}]\
 nets_matched=\{[grab $rpt {Design Nets Matched\s*\|\s*([^|]+)}]\} images=$nimg window_cycles=$win period_ns=$period\
 energy_uj_per_image=$uj"
