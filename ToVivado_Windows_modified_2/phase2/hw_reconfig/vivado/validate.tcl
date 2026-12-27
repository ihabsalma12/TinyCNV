# Correctness test with Vivado's own simulator (Windows and Linux). No timing or area numbers.
#   vivado -mode batch -source vivado/validate.tcl -tclargs <mem dir>              the RTL
#   vivado -mode batch -source vivado/validate.tcl -tclargs <mem dir> <build dir>  the routed netlist of rc_impl.tcl
# RTL    : 16 golden images, 35,978 internal values + the class each (tb_rc_top), then 32 images through the
#          AXI4-Stream wrapper (tb_rc_axis).
# Netlist: 2 images through the wrapper; checks the predicted class only. Slow: it prints a PROGRESS line every 500 cycles.
# Prints one VALIDATE line per test and VALIDATE_OK at the end only if every test passed.
set mem  [file normalize [lindex $argv 0]]
if {![file exists [file join $mem wb0.mem]]} { puts "ERROR: no weight files in $mem: vivado/mem is missing"; exit 2 }
set here   [file normalize [file dirname [info script]]/..]
set golden [file normalize $here/../export/golden]
if {![file exists [file join $golden img015 input.mem]]} { puts "ERROR: golden images not found in $golden"; exit 2 }
set rtl {}
foreach f {rc_pe.sv rc_pe_pair.sv rc_array.sv rc_top.sv rc_axis_top.sv} { lappend rtl [file join $here rtl $f] }
set build ""
if {[llength $argv] > 1} {
  set build [file normalize [lindex $argv 1]]
  if {![file exists [file join $build routed.dcp]]} { puts "ERROR: no routed.dcp in $build: run rc_impl.tcl first"; exit 2 }
}

source [file join $here vivado sim_common.tcl]

set all_ok 1
proc run_test {label top sources nimg pass_re line_re {netlist 0}} {
  set dir [file join $::here vivado sim_$label]
  file mkdir $dir
  set old [pwd]; cd $dir
  make_tb $top.sv tb_local.sv $nimg
  puts "== $label: simulating"
  if {$netlist} {
    compile_netlist $sources $top
  } else {
    tool xvlog -sv {*}$sources tb_local.sv
    tool xelab --timescale 1ns/1ps -s snap work.$top
  }
  set log [run_sim snap -R]
  cd $old
  foreach l [split $log \n] { if {[regexp $line_re $l]} { puts $l } }
  set ok [regexp $pass_re $log]
  puts "VALIDATE $label [expr {$ok ? {PASS} : {FAIL}}]"
  if {!$ok} { set ::all_ok 0; puts "  full output: [file join $dir xsim.out]" }
}

if {$build eq ""} {
  # RC_TEST=core or stream runs only that test (so both can run at the same time). Not set: both, one after the other.
  set only [expr {[info exists ::env(RC_TEST)] ? $::env(RC_TEST) : ""}]
  if {$only ne "stream"} { run_test core   tb_rc_top  $rtl 32 {STAGE3 16 of 16 images passed \(PASS\)} {^(RESULT|STAGE3|  MISMATCH)} }
  if {$only ne "core"} { run_test stream tb_rc_axis $rtl 32 {AXIS .* 32 images, bad=0 frame_err=0 .*-> PASS} {^AXIS} }
} else {
  set v [write_netlist $build]
  run_test netlist tb_rc_axis $v 2 {AXIS .* 2 images, bad=0 frame_err=0 .*-> PASS} {^AXIS} 1
}
if {$all_ok} { puts "VALIDATE_OK" } else { puts "VALIDATE_FAILED"; exit 1 }
