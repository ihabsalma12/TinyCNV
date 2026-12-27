# Vector-based power of one routed build from a SAIF recorded on real CIFAR-10 images.
#   vivado -mode batch -source vivado/power_saif.tcl -tclargs <out dir> <saif file>
# Prints POWER_SUMMARY with total, dynamic and device-static on-chip power (W) and Vivado's
# confidence level. Check the "Design Nets Matched" line of the report: a low match means the
# SAIF did not cover the design and the number must not be used.
set out  [file normalize [lindex $argv 0]]
set saif [file normalize [lindex $argv 1]]
open_checkpoint [file join $out routed.dcp]
read_saif -strip_path tb_power/dut $saif
set rpt [report_power -return_string]
set fh [open [file join $out power_saif.rpt] w]; puts $fh $rpt; close $fh
report_power -hierarchical_depth 3 -file [file join $out power_saif_hier.rpt]

proc grab {rpt pattern} {
  if {[regexp -line $pattern $rpt -> v]} { return [string trim $v] }
  return "n/a"
}
set total   [grab $rpt {Total On-Chip Power \(W\)\s*\|\s*([0-9.]+)}]
set dynamic [grab $rpt {^\|\s*Dynamic \(W\)\s*\|\s*([0-9.]+)}]
set static  [grab $rpt {Device Static \(W\)\s*\|\s*([0-9.]+)}]
set conf    [grab $rpt {Confidence Level\s*\|\s*(\w+)}]
set match   [grab $rpt {Design Nets Matched\s*\|\s*([^|]+)}]
puts "POWER_SUMMARY total_w=$total dynamic_w=$dynamic static_w=$static confidence=$conf nets_matched=\{$match\}"
