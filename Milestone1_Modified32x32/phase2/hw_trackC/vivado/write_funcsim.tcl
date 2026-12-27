# Write the post-route functional netlist of one routed build, for SAIF simulation in xsim.
#   vivado -mode batch -source vivado/write_funcsim.tcl -tclargs <out dir with routed.dcp>
# Simulating the routed netlist (not the RTL) makes the SAIF net names match the design that
# report_power analyses, so almost every net gets real switching activity.
set out [file normalize [lindex $argv 0]]
open_checkpoint [file join $out routed.dcp]
write_verilog -mode funcsim -force [file join $out funcsim.v]
puts "FUNCSIM_WRITTEN [file join $out funcsim.v]"
