# Quick check before the full run: does Vivado accept the RTL and find the weight files?
#   vivado -mode batch -source vivado/check_elab.tcl -tclargs <mem dir> [part]
# Reads and elaborates only: no optimisation, no placement, no timing numbers.
set mem  [file normalize [lindex $argv 0]]
set part [expr {[llength $argv] > 1 ? [lindex $argv 1] : "xczu9eg-ffvb1156-2-e"}]
if {[llength [get_parts -quiet $part]] == 0} { puts "ERROR: part $part is not installed in this Vivado"; exit 2 }
if {![file exists [file join $mem wb0.mem]]} { puts "ERROR: no weight files in $mem: vivado/mem is missing"; exit 2 }
set here [file normalize [file dirname [info script]]/..]
foreach f {rc_pe.sv rc_pe_pair.sv rc_array.sv rc_top.sv rc_axis_top.sv} { read_verilog -sv [file join $here rtl $f] }
synth_design -rtl -top rc_axis_top -part $part -mode out_of_context -generic "MDIR=\"$mem\"" -generic FCK=4 -generic MULT=2
puts "ELAB_OK part=$part mem=$mem"
