# Shared helpers for the FINN build scripts (Windows and Linux). Loaded by the other .tcl files.
set here [file normalize [file dirname [info script]]]

proc fail {msg} { puts "ERROR: $msg"; exit 1 }
proc slurp {f} { set fh [open $f r]; fconfigure $fh -encoding utf-8; set s [read $fh]; close $fh; return $s }
proc spit {f s} { set fh [open $f w]; fconfigure $fh -encoding utf-8 -translation lf; puts -nonewline $fh $s; close $fh }

# Folder with the generated sources of one option
proc src_dir {opt} {
  set d [file join $::here .. build $opt src]
  if {![file exists [file join $d rtl finn_design_wrapper.sv]]} { fail "no generated sources for option '$opt' in $d" }
  return [file normalize $d]
}

# Folder with the Verilog that Vitis HLS made for one block, or "" if there is none
proc hls_verilog {opt l} {
  set p [file join $::here hls_$opt $l project_$l]
  foreach d {sol1/impl/ip/hdl/verilog sol1/syn/verilog hls/impl/ip/hdl/verilog hls/syn/verilog} {
    if {[llength [glob -nocomplain [file join $p $d *.v]]]} { return [file join $p $d] }
  }
  return ""
}

# Copy the RTL of an option to <dst>, with the real folder of the weights and thresholds written in.
# mode hls    : the four HLS blocks come from Vitis HLS (run hls.tcl first)
# mode standin: they come from the hand-written ../sim/hls_standins.sv. These are NOT FINN output: say so in the report.
# Returns the file list, packages first.
proc prepare_rtl {opt mode dst} {
  set src [src_dir $opt]
  file delete -force $dst
  file mkdir $dst
  file copy [file join $src mem] [file join $dst mem]
  set mem [file join $dst mem]
  set pk {}; set rest {}
  foreach f [lsort [glob [file join $src rtl *]]] {
    set o [file join $dst [file tail $f]]
    spit $o [string map [list "@MEMDIR@" $mem] [slurp $f]]
    if {[string match *_pkg.sv $f]} { lappend pk $o } else { lappend rest $o }
  }
  if {$mode eq "hls"} {
    foreach l {Pool_hls_0 Pool_hls_1 Pool_hls_2 ElementwiseAdd_hls_0} {
      set v [hls_verilog $opt $l]
      if {$v eq ""} { fail "no Verilog for $l: run hls.bat first, or use mode standin" }
      set vs [glob [file join $v *.v]]
      foreach f [glob -nocomplain [file join $v *.dat]] { file copy $f $mem }
      foreach f [lsort $vs] {
        set o [file join $dst [file tail $f]]
        if {[file exists $o]} { fail "two files are named [file tail $f]" }
        spit $o [regsub -all {"\./([^"/]+\.dat)"} [slurp $f] "\"$mem/\\1\""]
        lappend rest $o
      }
    }
  } elseif {$mode eq "standin"} {
    foreach f [list [file join $src standin hls_standins.sv] [file join $src standin hls_wrappers.sv]] {
      set o [file join $dst [file tail $f]]
      spit $o [string map [list "@MEMDIR@" $mem] [slurp $f]]
      lappend rest $o
    }
    file copy [file join $src standin bias.mem] $mem
  } else { fail "mode must be hls or standin" }
  return [concat $pk $rest]
}

# xvlog, xelab and xsim are .bat files on Windows
proc exe_of {name} {
  set exe $name
  if {$::tcl_platform(platform) eq "windows"} { append exe .bat }
  if {[info exists ::env(XILINX_VIVADO)]} {
    set full [file join $::env(XILINX_VIVADO) bin $exe]
    if {[file exists $full]} { set exe $full }
  }
  return $exe
}
proc tool {name args} {
  set failed [catch {exec [exe_of $name] {*}$args 2>@1} log]
  spit $name.out $log
  if {$failed} { puts $log; fail "$name stopped (full text above, in [pwd])" }
  return $log
}

# Run the simulation and show its output while it runs. Returns the full text.
proc run_sim {args} {
  file delete xsim.out
  set exe [exe_of xsim]
  set failed [catch {exec $exe {*}$args -log xsim.out >@stdout 2>@stdout} msg]
  if {![file exists xsim.out]} { return [tool xsim {*}$args] }      ;# no live output possible: run it silently
  set log [slurp xsim.out]
  if {$failed} { fail "xsim stopped: $msg (full text in [file join [pwd] xsim.out])" }
  return $log
}

# Simulate a design with the golden images. saif = 1 also records the switching activity of the last two images.
proc simulate {dir files nimg period {netlist 0} {saif 0}} {
  file mkdir $dir
  set old [pwd]; cd $dir
  # paths and numbers are written into a copy: passing quotes through .bat files is fragile
  spit tb_local.sv [string map [list "@GOLDEN@" [file join $::here golden] "NIMG = 16" "NIMG = $nimg" \
    "PERIOD = 5.0" "PERIOD = $period" "SAIF = 0" "SAIF = $saif"] [slurp [file join $::here tb_finn.sv]]]
  tool xvlog [file join $::env(XILINX_VIVADO) data verilog src glbl.v]
  set v {}; set sv {}
  foreach f $files { if {[string match *.sv $f]} { lappend sv $f } else { lappend v $f } }
  # long file lists go through a file (Windows limits the length of a command)
  if {[llength $sv]} { spit sv.f [join $sv \n]\n; tool xvlog -sv -f sv.f }
  if {[llength $v]}  { spit v.f  [join $v \n]\n;  tool xvlog --relax -f v.f }
  tool xvlog -sv tb_local.sv
  # AMD's simulator guide (UG900): activity can only be recorded with -debug typical. It is slower, so only then.
  set dbg [expr {$saif ? {-debug typical} : {}}]
  puts "== compiling the simulation (several minutes for a netlist, no output)"
  tool xelab {*}$dbg -L unisims_ver -L secureip --timescale 1ns/1ps -s snap work.tb_finn work.glbl
  if {$saif} {
    # the testbench stops once when the pipeline is full and once at the end
    spit saif.tcl "run all\nputs {RECORDING two images}\nopen_saif activity.saif\nsource [file join $::here log_all.tcl]\nlog_blocks /tb_finn/dut\nrun all\nclose_saif\nquit\n"
    file delete activity.saif
    set log [run_sim snap -tclbatch saif.tcl]
  } else { set log [run_sim snap -R] }
  cd $old
  set line "no result"
  foreach l [split $log \n] { if {[regexp {^SIM_RESULT} $l]} { set line $l } }
  puts "\n$line"
  if {![regexp {^SIM_RESULT\s+OK\M} $line]} { puts "full output: [file join $dir xsim.out]"; return "" }
  return $line
}
