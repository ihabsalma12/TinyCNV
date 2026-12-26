# Optional: pack the stitched design as one Vivado IP block (AXI-Stream in, AXI-Stream out).
#   vivado -mode batch -source package_ip.tcl -tclargs <option> <hls|standin> [part]
source [file join [file dirname [file normalize [info script]]] common.tcl]
lassign $argv opt mode part
if {$mode eq ""} { fail "usage: package_ip.tcl <match|half|quarter> <hls|standin> \[part\]" }
if {$part eq ""} { set part xczu9eg-ffvb1156-2-e }
set dir [file join $here ip_${opt}_$mode]
set files [prepare_rtl $opt $mode [file join $dir src]]
create_project -force finn_ip [file join $dir project] -part $part
add_files -norecurse $files
set_property top finn_design_wrapper [current_fileset]
update_compile_order -fileset sources_1
ipx::package_project -root_dir [file join $dir ip] -vendor user.org -library finn -taxonomy /UserIP -import_files
set core [ipx::current_core]
foreach b {s_axis_0 m_axis_0} { ipx::associate_bus_interfaces -busif $b -clock ap_clk $core }
ipx::update_checksums $core
ipx::save_core $core
puts "IP_OK [file join $dir ip]"
