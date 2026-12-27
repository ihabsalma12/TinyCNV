# Simulate with the 16 golden images in Vivado's simulator. Checks all 160 logits and measures the cycles.
#   vivado -mode batch -source validate.tcl -tclargs <option> <hls|standin>            the RTL (this is the "rtlsim")
#   vivado -mode batch -source validate.tcl -tclargs <option> <hls|standin> <out dir>  the routed netlist, 2 images
source [file join [file dirname [file normalize [info script]]] common.tcl]
lassign $argv opt mode build
if {$mode eq ""} { fail "usage: validate.tcl <match|half|quarter> <hls|standin> \[out dir\]" }
if {$build eq ""} {
  set dir [file join $here sim_${opt}_$mode]
  set files [prepare_rtl $opt $mode [file join $dir src]]
  puts "== simulating the RTL, 16 images (a line appears after each image)"
  set r [simulate $dir $files 16 5.0]
} else {
  set build [file normalize $build]
  if {![file exists [file join $build routed.dcp]]} { fail "no routed.dcp in $build: run impl.tcl first" }
  # FK_PHASE=write: only write the netlist. FK_PHASE=sim: use the netlist that was written. Not set: both in one run.
  set phase [expr {[info exists ::env(FK_PHASE)] ? $::env(FK_PHASE) : ""}]
  if {$phase ne "sim"} {
    open_checkpoint [file join $build routed.dcp]
    write_verilog -mode funcsim -force [file join $build funcsim.v]
  }
  if {$phase eq "write"} { puts "NETLIST_OK"; exit 0 }
  if {![file exists [file join $build funcsim.v]]} { fail "no funcsim.v in $build" }
  puts "== simulating the routed netlist, 2 images (can take long, a line appears after each image)"
  set r [simulate [file join $build sim_netlist] [list [file join $build funcsim.v]] 2 5.0 1]
}
if {$r eq ""} { puts "VALIDATE_FAILED"; exit 1 }
puts "VALIDATE_OK option=$opt hls_blocks=$mode"
