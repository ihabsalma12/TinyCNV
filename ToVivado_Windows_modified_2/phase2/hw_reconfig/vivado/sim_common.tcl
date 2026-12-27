# Shared by validate.tcl and power.tcl: runs Vivado's own simulator (Windows and Linux).
# The caller sets: here (hw_reconfig folder), mem (weight files), golden (reference images).
proc exe_of {name} {
  set exe $name
  if {$::tcl_platform(platform) eq "windows"} { append exe .bat }      ;# xvlog, xelab and xsim are .bat files on Windows
  if {[info exists ::env(XILINX_VIVADO)]} {
    set full [file join $::env(XILINX_VIVADO) bin $exe]
    if {[file exists $full]} { set exe $full }
  }
  return $exe
}
proc tool {name args} {
  set failed [catch {exec [exe_of $name] {*}$args 2>@1} log]
  set fh [open $name.out w]; puts $fh $log; close $fh
  if {$failed} { puts $log; puts "VALIDATE_FAILED: $name stopped with an error (full text above, in [pwd])"; exit 1 }
  return $log
}
# Runs the simulation and shows its output while it runs. Returns the full text.
proc run_sim {args} {
  file delete xsim.out
  set exe [exe_of xsim]
  set failed [catch {exec $exe {*}$args -log xsim.out >@stdout 2>@stdout} msg]
  if {![file exists xsim.out]} { return [tool xsim {*}$args] }         ;# no live output possible: run it silently
  set fh [open xsim.out r]; set log [read $fh]; close $fh
  if {$failed} { puts $log; puts "VALIDATE_FAILED: xsim stopped with an error: $msg (in [pwd])"; exit 1 }
  return $log
}
# Copy of a testbench with the folders and numbers written in: passing paths and quotes through .bat files is fragile.
proc make_tb {tb out nimg {period 10.0} {saif 0}} {
  set fh [open [file join $::here tb $tb] r]; set s [read $fh]; close $fh
  set s [string map [list "`MDIR" "\"$::mem\"" "\"../export/golden\"" "\"$::golden\"" "int nimg = 32;" "int nimg = $nimg;" \
    "PERIOD_NS = 10.0" "PERIOD_NS = $period" "SAIF = 0)" "SAIF = $saif)"] $s]
  set fh [open $out w]; puts -nonewline $fh $s; close $fh
}
# Finished circuit (routed.dcp) as Verilog. Written once per build.
proc write_netlist {build} {
  set v [file join $build funcsim.v]; set dcp [file join $build routed.dcp]
  if {[file exists $v] && [file mtime $v] > [file mtime $dcp]} { return $v }
  puts "== writing the finished circuit as Verilog"
  if {[llength [current_design -quiet]] == 0} { open_checkpoint $dcp }
  write_verilog -mode funcsim -force $v
  return $v
}
proc compile_netlist {v top args} {
  puts "== compiling the finished circuit (several minutes, no output)"
  tool xvlog [file join $::env(XILINX_VIVADO) data verilog src glbl.v] $v
  tool xvlog -sv -d NETLIST tb_local.sv
  tool xelab {*}$args -L unisims_ver -L secureip --timescale 1ns/1ps -s snap work.$top work.glbl
}
