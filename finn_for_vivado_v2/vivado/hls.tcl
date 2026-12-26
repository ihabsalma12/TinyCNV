# Step 1: turn FINN's C++ for the four HLS blocks (three max-pools and the bias adder) into Verilog. A few minutes.
# Normally run through hls.bat, which finds the tool:   hls.bat match
# By hand:   set FINN_OPTION=match     then
#   vitis-run --mode hls --tcl hls.tcl      (2024.2 and all later versions)
#   vitis_hls -f hls.tcl                    (2024.2 only: this program no longer exists from 2025.1 on)
# FINN_OPTION: match, half or quarter. FINN_PART: only if you use another FPGA part than xczu9eg-ffvb1156-2-e.
# The commands are the ones in FINN's own hls_syn_<layer>.tcl.
source [file join [file dirname [file normalize [info script]]] common.tcl]
set opt  [expr {[info exists ::env(FINN_OPTION)] ? [string trim $::env(FINN_OPTION)] : "match"}]
set part [expr {[info exists ::env(FINN_PART)] ? [string trim $::env(FINN_PART)] : "xczu9eg-ffvb1156-2-e"}]
set src  [file normalize [file join $here .. build $opt src]]
if {![file exists [file join $src hls]]} { puts "ERROR: no sources for option '$opt' in $src"; exit 1 }
set ok 1
# FINN_LAYER: only this block (so the four can run at the same time). Not set: all four, one after the other.
set layers [expr {[info exists ::env(FINN_LAYER)] ? [list [string trim $::env(FINN_LAYER)]] : {Pool_hls_0 Pool_hls_1 Pool_hls_2 ElementwiseAdd_hls_0}}]
foreach l $layers {
  set d [file join $here hls_$opt $l]
  file delete -force $d
  file mkdir [file dirname $d]
  file copy [file join $src hls $l] $d
  cd $d
  # newer versions prefer open_component; open_project is kept there for scripts like this one
  set comp [catch {open_project project_$l} msg]
  if {$comp} { puts "open_project: $msg. Trying open_component."; open_component -reset project_$l -flow_target vivado }
  add_files $d/top_$l.cpp -cflags "-std=c++14 -I$src/hlslib/finn-hlslib -I$src/hlslib/custom_hls"
  set_top $l
  if {!$comp} { open_solution sol1 }
  set_part $part
  set_param hls.enable_hidden_option_error false
  config_compile -disable_unroll_code_size_check -pipeline_style flp
  config_interface -m_axi_addr64
  config_rtl -module_auto_prefix
  config_rtl -deadlock_detection none
  create_clock -period 5.0 -name default
  csynth_design
  # the Verilog exists after csynth_design; the IP package is extra
  if {[catch {export_design -format ip_catalog} msg]} { puts "WARNING: export_design: $msg" }
  if {$comp} { close_component } else { close_project }
  set v [hls_verilog $opt $l]
  set n [expr {$v eq "" ? 0 : [llength [glob [file join $v *.v]]]}]
  puts "HLS_RESULT $l verilog_files=$n"
  if {$n == 0} { set ok 0 }
}
puts [expr {$ok ? "HLS_OK $opt $part" : "HLS_FAILED"}]
exit [expr {!$ok}]
