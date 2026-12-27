set_param general.maxThreads 4
read_verilog -sv mb.sv
synth_design -top mb -part xczu9eg-ffvb1156-2-e
create_clock -period 5 [get_ports clk]
opt_design; place_design; route_design
write_checkpoint -force mb.dcp
write_verilog -force -mode funcsim net.v
set bin E:/AMDDesignTools/2026.2/Vivado/bin
set f [open saif.tcl w]; puts $f "run all\nopen_saif a.saif\nlog_saif \[get_objects -r /tb/dut/*\]\nrun all\nclose_saif\nquit"; close $f
puts [exec cmd /c $bin/xvlog.bat net.v 2>@1]
puts [exec cmd /c $bin/xvlog.bat -sv tb.sv 2>@1]
puts [exec cmd /c $bin/xvlog.bat E:/AMDDesignTools/2026.2/data/verilog/src/glbl.v 2>@1]
puts [exec cmd /c $bin/xelab.bat -debug typical -L unisims_ver tb glbl -s snap 2>@1]
puts [exec cmd /c $bin/xsim.bat snap -tclbatch saif.tcl 2>@1]
read_saif -strip_path tb/dut a.saif
report_power -hierarchical_depth 4 -file hier.rpt
report_utilization -hierarchical -hierarchical_depth 2 -file util.rpt
puts "WNS [get_property SLACK [get_timing_paths]]"
puts MB_OK
