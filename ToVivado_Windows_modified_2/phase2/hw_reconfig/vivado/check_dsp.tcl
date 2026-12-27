# Quick check before the long build: does one pair of PEs use ONE DSP? Synthesises only that small block.
#   vivado -mode batch -source vivado/check_dsp.tcl [-tclargs <part>]
set part [expr {[llength $argv] > 0 ? [lindex $argv 0] : "xczu9eg-ffvb1156-2-e"}]
set here [file normalize [file dirname [info script]]/..]
read_verilog -sv [file join $here rtl rc_pe_pair.sv]
synth_design -top rc_pe_pair -part $part -mode out_of_context -generic MULT=2
set n [llength [get_cells -quiet -hierarchical -filter {REF_NAME == DSP48E2}]]
puts "DSP_CHECK dsps_per_pair=$n expected=1"
if {$n == 1} { puts "DSP_OK" } else { puts "ERROR: a pair of PEs uses $n DSPs, not 1"; exit 1 }
