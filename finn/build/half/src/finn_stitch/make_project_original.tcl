create_project finn_vivado_stitch_proj /tmp/finn_build/vivado_stitch_proj_23xdx5ut -part xczu9eg-ffvb1156-2-e
set_msg_config -id {[BD 41-1753]} -suppress
set_property ip_repo_paths [list $::env(FINN_ROOT)/finn-rtllib/memstream /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_0_bowgce68 /tmp/finn_build/half/code_gen_ipgen_FMPadding_rtl_0_kpxk5pah /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_1_lbabnkka /tmp/finn_build/half/code_gen_ipgen_ConvolutionInputGenerator_rtl_0_n89ky3da /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_2_vetigcio /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_0_1rk4hqsc /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_3_xrhxy2cb /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_0_csx4jetn /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_4_i8qrr6df /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_1_8mvt780x /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_5_ezhkk64r /tmp/finn_build/half/code_gen_ipgen_Thresholding_rtl_0_wqcy9qjk /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_6_w8o2nc51 /tmp/finn_build/half/code_gen_ipgen_Pool_hls_0_3j54oluk/project_Pool_hls_0/sol1/impl/ip /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_7_e2oygqr1 /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_2_cr1ejhl_ /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_8_0favj4ev /tmp/finn_build/half/code_gen_ipgen_FMPadding_rtl_1_o22yvyv9 /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_9_gtduzdl3 /tmp/finn_build/half/code_gen_ipgen_ConvolutionInputGenerator_rtl_1_y6_k7h9w /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_10_64uybw6z /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_3_tm2c0rit /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_11_02newkn7 /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_1_glc81bgv /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_12_l8an03u2 /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_4_1bf1rbek /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_13_p4bj7kh5 /tmp/finn_build/half/code_gen_ipgen_Thresholding_rtl_1_9la_bmzy /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_14_b4z3ilww /tmp/finn_build/half/code_gen_ipgen_Pool_hls_1_nsxrdap7/project_Pool_hls_1/sol1/impl/ip /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_15_o8als8ks /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_5_xm80zsqm /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_16_eo0d_fup /tmp/finn_build/half/code_gen_ipgen_FMPadding_rtl_2_uatedq7l /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_17_v6nm63wd /tmp/finn_build/half/code_gen_ipgen_ConvolutionInputGenerator_rtl_2_8jrx5n8f /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_18_mnwou1zl /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_6_a12pewpd /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_19_93046d_g /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_2_e_9i50rm /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_20_bz3lb3g9 /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_7_hpwdiisu /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_21_644fomcw /tmp/finn_build/half/code_gen_ipgen_Thresholding_rtl_2_uc3cn1xq /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_22_r6n_pun0 /tmp/finn_build/half/code_gen_ipgen_Pool_hls_2_syoe47ey/project_Pool_hls_2/sol1/impl/ip /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_23_5v1i33dw /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_8_5plmom2q /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_24_slxig6xd /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_3_cognzji2 /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_25_q81pqgg_ /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_9_dhsosve9 /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_26_x16tou38 /tmp/finn_build/half/code_gen_ipgen_Thresholding_rtl_3_rkdem0yw /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_27_4uxxhxvd /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_4_6e4cz0xw /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_28_regjg2cq /tmp/finn_build/half/code_gen_ipgen_ElementwiseAdd_hls_0_vbzux98n/project_ElementwiseAdd_hls_0/sol1/impl/ip /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_29_cl70lxrc] [current_project]
update_ip_catalog
create_bd_design "finn_design"
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_0_bowgce68/StreamingFIFO_rtl_0.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_0 StreamingFIFO_rtl_0
add_files -norecurse /opt/finn/finn-rtllib/pad/hdl/pad.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_FMPadding_rtl_0_kpxk5pah/FMPadding_rtl_0.v
create_bd_cell -type module -reference FMPadding_rtl_0 FMPadding_rtl_0
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_1_lbabnkka/StreamingFIFO_rtl_1.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_1 StreamingFIFO_rtl_1
add_files -norecurse /opt/finn/finn-rtllib/swg/swg_pkg.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_ConvolutionInputGenerator_rtl_0_n89ky3da/ConvolutionInputGenerator_rtl_0_wrapper.v
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_ConvolutionInputGenerator_rtl_0_n89ky3da/ConvolutionInputGenerator_rtl_0_impl.sv
add_files -norecurse /opt/finn/finn-rtllib/swg/swg_common.sv
create_bd_cell -type module -reference ConvolutionInputGenerator_rtl_0 ConvolutionInputGenerator_rtl_0
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_2_vetigcio/StreamingFIFO_rtl_2.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_2 StreamingFIFO_rtl_2
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/dwc_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/vpc.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_0_1rk4hqsc/StreamingDataWidthConverter_rtl_0.v
create_bd_cell -type module -reference StreamingDataWidthConverter_rtl_0 StreamingDataWidthConverter_rtl_0
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_3_xrhxy2cb/StreamingFIFO_rtl_3.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_3 StreamingFIFO_rtl_3
create_bd_cell -type hier MVAU_rtl_0
create_bd_pin -dir I -type clk /MVAU_rtl_0/ap_clk
create_bd_pin -dir I -type rst /MVAU_rtl_0/ap_rst_n
create_bd_intf_pin -mode Master -vlnv xilinx.com:interface:axis_rtl:1.0 /MVAU_rtl_0/out0_V
create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:axis_rtl:1.0 /MVAU_rtl_0/in0_V
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_0_csx4jetn/MVAU_rtl_0_wrapper.v
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_pkg.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_vvu_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/replay_buffer.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_vvu_8sx9_dsp58.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/add_multi.sv
create_bd_cell -type hier -reference MVAU_rtl_0 /MVAU_rtl_0/MVAU_rtl_0
connect_bd_net [get_bd_pins MVAU_rtl_0/ap_clk] [get_bd_pins MVAU_rtl_0/MVAU_rtl_0/ap_clk2x]
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_0_csx4jetn/MVAU_rtl_0_memstream_wrapper.v
add_files -norecurse /opt/finn/finn-rtllib/axi/hdl/axilite.sv
add_files -norecurse /opt/finn/finn-rtllib/memstream/hdl/memstream_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/memstream/hdl/memstream.sv
create_bd_cell -type hier -reference MVAU_rtl_0_memstream_wrapper /MVAU_rtl_0/MVAU_rtl_0_wstrm
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_0/MVAU_rtl_0_wstrm/m_axis_0] [get_bd_intf_pins MVAU_rtl_0/MVAU_rtl_0/in1_V]
connect_bd_net [get_bd_pins MVAU_rtl_0/ap_rst_n] [get_bd_pins MVAU_rtl_0/MVAU_rtl_0_wstrm/ap_rst_n]
connect_bd_net [get_bd_pins MVAU_rtl_0/ap_clk] [get_bd_pins MVAU_rtl_0/MVAU_rtl_0_wstrm/ap_clk]
connect_bd_net [get_bd_pins MVAU_rtl_0/ap_clk] [get_bd_pins MVAU_rtl_0/MVAU_rtl_0_wstrm/ap_clk2x]
connect_bd_net [get_bd_pins MVAU_rtl_0/ap_rst_n] [get_bd_pins MVAU_rtl_0/MVAU_rtl_0/ap_rst_n]
connect_bd_net [get_bd_pins MVAU_rtl_0/ap_clk] [get_bd_pins MVAU_rtl_0/MVAU_rtl_0/ap_clk]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_0/in0_V] [get_bd_intf_pins MVAU_rtl_0/MVAU_rtl_0/in0_V]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_0/out0_V] [get_bd_intf_pins MVAU_rtl_0/MVAU_rtl_0/out0_V]
save_bd_design
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_4_i8qrr6df/StreamingFIFO_rtl_4.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_4 StreamingFIFO_rtl_4
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/dwc_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/vpc.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_1_8mvt780x/StreamingDataWidthConverter_rtl_1.v
create_bd_cell -type module -reference StreamingDataWidthConverter_rtl_1 StreamingDataWidthConverter_rtl_1
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_5_ezhkk64r/StreamingFIFO_rtl_5.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_5 StreamingFIFO_rtl_5
add_files -norecurse /opt/finn/finn-rtllib/axi/hdl/axilite.sv
add_files -norecurse /opt/finn/finn-rtllib/thresholding/hdl/thresholding_pkg.sv
add_files -norecurse /opt/finn/finn-rtllib/thresholding/hdl/thresholding.sv
add_files -norecurse /opt/finn/finn-rtllib/thresholding/hdl/thresholding_axi.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_Thresholding_rtl_0_wqcy9qjk/Thresholding_rtl_0.v
create_bd_cell -type module -reference Thresholding_rtl_0 Thresholding_rtl_0
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_6_w8o2nc51/StreamingFIFO_rtl_6.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_6 StreamingFIFO_rtl_6
create_bd_cell -type ip -vlnv xilinx.com:hls:Pool_hls_0:1.0 Pool_hls_0
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_7_e2oygqr1/StreamingFIFO_rtl_7.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_7 StreamingFIFO_rtl_7
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/dwc_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/vpc.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_2_cr1ejhl_/StreamingDataWidthConverter_rtl_2.v
create_bd_cell -type module -reference StreamingDataWidthConverter_rtl_2 StreamingDataWidthConverter_rtl_2
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_8_0favj4ev/StreamingFIFO_rtl_8.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_8 StreamingFIFO_rtl_8
add_files -norecurse /opt/finn/finn-rtllib/pad/hdl/pad.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_FMPadding_rtl_1_o22yvyv9/FMPadding_rtl_1.v
create_bd_cell -type module -reference FMPadding_rtl_1 FMPadding_rtl_1
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_9_gtduzdl3/StreamingFIFO_rtl_9.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_9 StreamingFIFO_rtl_9
add_files -norecurse /opt/finn/finn-rtllib/swg/swg_pkg.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_ConvolutionInputGenerator_rtl_1_y6_k7h9w/ConvolutionInputGenerator_rtl_1_wrapper.v
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_ConvolutionInputGenerator_rtl_1_y6_k7h9w/ConvolutionInputGenerator_rtl_1_impl.sv
add_files -norecurse /opt/finn/finn-rtllib/swg/swg_common.sv
create_bd_cell -type module -reference ConvolutionInputGenerator_rtl_1 ConvolutionInputGenerator_rtl_1
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_10_64uybw6z/StreamingFIFO_rtl_10.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_10 StreamingFIFO_rtl_10
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/dwc_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/vpc.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_3_tm2c0rit/StreamingDataWidthConverter_rtl_3.v
create_bd_cell -type module -reference StreamingDataWidthConverter_rtl_3 StreamingDataWidthConverter_rtl_3
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_11_02newkn7/StreamingFIFO_rtl_11.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_11 StreamingFIFO_rtl_11
create_bd_cell -type hier MVAU_rtl_1
create_bd_pin -dir I -type clk /MVAU_rtl_1/ap_clk
create_bd_pin -dir I -type rst /MVAU_rtl_1/ap_rst_n
create_bd_intf_pin -mode Master -vlnv xilinx.com:interface:axis_rtl:1.0 /MVAU_rtl_1/out0_V
create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:axis_rtl:1.0 /MVAU_rtl_1/in0_V
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_1_glc81bgv/MVAU_rtl_1_wrapper.v
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_pkg.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_vvu_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/replay_buffer.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_vvu_8sx9_dsp58.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/add_multi.sv
create_bd_cell -type hier -reference MVAU_rtl_1 /MVAU_rtl_1/MVAU_rtl_1
connect_bd_net [get_bd_pins MVAU_rtl_1/ap_clk] [get_bd_pins MVAU_rtl_1/MVAU_rtl_1/ap_clk2x]
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_1_glc81bgv/MVAU_rtl_1_memstream_wrapper.v
add_files -norecurse /opt/finn/finn-rtllib/axi/hdl/axilite.sv
add_files -norecurse /opt/finn/finn-rtllib/memstream/hdl/memstream_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/memstream/hdl/memstream.sv
create_bd_cell -type hier -reference MVAU_rtl_1_memstream_wrapper /MVAU_rtl_1/MVAU_rtl_1_wstrm
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_1/MVAU_rtl_1_wstrm/m_axis_0] [get_bd_intf_pins MVAU_rtl_1/MVAU_rtl_1/in1_V]
connect_bd_net [get_bd_pins MVAU_rtl_1/ap_rst_n] [get_bd_pins MVAU_rtl_1/MVAU_rtl_1_wstrm/ap_rst_n]
connect_bd_net [get_bd_pins MVAU_rtl_1/ap_clk] [get_bd_pins MVAU_rtl_1/MVAU_rtl_1_wstrm/ap_clk]
connect_bd_net [get_bd_pins MVAU_rtl_1/ap_clk] [get_bd_pins MVAU_rtl_1/MVAU_rtl_1_wstrm/ap_clk2x]
connect_bd_net [get_bd_pins MVAU_rtl_1/ap_rst_n] [get_bd_pins MVAU_rtl_1/MVAU_rtl_1/ap_rst_n]
connect_bd_net [get_bd_pins MVAU_rtl_1/ap_clk] [get_bd_pins MVAU_rtl_1/MVAU_rtl_1/ap_clk]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_1/in0_V] [get_bd_intf_pins MVAU_rtl_1/MVAU_rtl_1/in0_V]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_1/out0_V] [get_bd_intf_pins MVAU_rtl_1/MVAU_rtl_1/out0_V]
save_bd_design
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_12_l8an03u2/StreamingFIFO_rtl_12.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_12 StreamingFIFO_rtl_12
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/dwc_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/vpc.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_4_1bf1rbek/StreamingDataWidthConverter_rtl_4.v
create_bd_cell -type module -reference StreamingDataWidthConverter_rtl_4 StreamingDataWidthConverter_rtl_4
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_13_p4bj7kh5/StreamingFIFO_rtl_13.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_13 StreamingFIFO_rtl_13
add_files -norecurse /opt/finn/finn-rtllib/axi/hdl/axilite.sv
add_files -norecurse /opt/finn/finn-rtllib/thresholding/hdl/thresholding_pkg.sv
add_files -norecurse /opt/finn/finn-rtllib/thresholding/hdl/thresholding.sv
add_files -norecurse /opt/finn/finn-rtllib/thresholding/hdl/thresholding_axi.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_Thresholding_rtl_1_9la_bmzy/Thresholding_rtl_1.v
create_bd_cell -type module -reference Thresholding_rtl_1 Thresholding_rtl_1
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_14_b4z3ilww/StreamingFIFO_rtl_14.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_14 StreamingFIFO_rtl_14
create_bd_cell -type ip -vlnv xilinx.com:hls:Pool_hls_1:1.0 Pool_hls_1
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_15_o8als8ks/StreamingFIFO_rtl_15.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_15 StreamingFIFO_rtl_15
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/dwc_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/vpc.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_5_xm80zsqm/StreamingDataWidthConverter_rtl_5.v
create_bd_cell -type module -reference StreamingDataWidthConverter_rtl_5 StreamingDataWidthConverter_rtl_5
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_16_eo0d_fup/StreamingFIFO_rtl_16.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_16 StreamingFIFO_rtl_16
add_files -norecurse /opt/finn/finn-rtllib/pad/hdl/pad.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_FMPadding_rtl_2_uatedq7l/FMPadding_rtl_2.v
create_bd_cell -type module -reference FMPadding_rtl_2 FMPadding_rtl_2
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_17_v6nm63wd/StreamingFIFO_rtl_17.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_17 StreamingFIFO_rtl_17
add_files -norecurse /opt/finn/finn-rtllib/swg/swg_pkg.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_ConvolutionInputGenerator_rtl_2_8jrx5n8f/ConvolutionInputGenerator_rtl_2_wrapper.v
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_ConvolutionInputGenerator_rtl_2_8jrx5n8f/ConvolutionInputGenerator_rtl_2_impl.sv
add_files -norecurse /opt/finn/finn-rtllib/swg/swg_common.sv
create_bd_cell -type module -reference ConvolutionInputGenerator_rtl_2 ConvolutionInputGenerator_rtl_2
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_18_mnwou1zl/StreamingFIFO_rtl_18.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_18 StreamingFIFO_rtl_18
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/dwc_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/vpc.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_6_a12pewpd/StreamingDataWidthConverter_rtl_6.v
create_bd_cell -type module -reference StreamingDataWidthConverter_rtl_6 StreamingDataWidthConverter_rtl_6
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_19_93046d_g/StreamingFIFO_rtl_19.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_19 StreamingFIFO_rtl_19
create_bd_cell -type hier MVAU_rtl_2
create_bd_pin -dir I -type clk /MVAU_rtl_2/ap_clk
create_bd_pin -dir I -type rst /MVAU_rtl_2/ap_rst_n
create_bd_intf_pin -mode Master -vlnv xilinx.com:interface:axis_rtl:1.0 /MVAU_rtl_2/out0_V
create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:axis_rtl:1.0 /MVAU_rtl_2/in0_V
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_2_e_9i50rm/MVAU_rtl_2_wrapper.v
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_pkg.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_vvu_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/replay_buffer.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_vvu_8sx9_dsp58.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/add_multi.sv
create_bd_cell -type hier -reference MVAU_rtl_2 /MVAU_rtl_2/MVAU_rtl_2
connect_bd_net [get_bd_pins MVAU_rtl_2/ap_clk] [get_bd_pins MVAU_rtl_2/MVAU_rtl_2/ap_clk2x]
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_2_e_9i50rm/MVAU_rtl_2_memstream_wrapper.v
add_files -norecurse /opt/finn/finn-rtllib/axi/hdl/axilite.sv
add_files -norecurse /opt/finn/finn-rtllib/memstream/hdl/memstream_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/memstream/hdl/memstream.sv
create_bd_cell -type hier -reference MVAU_rtl_2_memstream_wrapper /MVAU_rtl_2/MVAU_rtl_2_wstrm
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_2/MVAU_rtl_2_wstrm/m_axis_0] [get_bd_intf_pins MVAU_rtl_2/MVAU_rtl_2/in1_V]
connect_bd_net [get_bd_pins MVAU_rtl_2/ap_rst_n] [get_bd_pins MVAU_rtl_2/MVAU_rtl_2_wstrm/ap_rst_n]
connect_bd_net [get_bd_pins MVAU_rtl_2/ap_clk] [get_bd_pins MVAU_rtl_2/MVAU_rtl_2_wstrm/ap_clk]
connect_bd_net [get_bd_pins MVAU_rtl_2/ap_clk] [get_bd_pins MVAU_rtl_2/MVAU_rtl_2_wstrm/ap_clk2x]
connect_bd_net [get_bd_pins MVAU_rtl_2/ap_rst_n] [get_bd_pins MVAU_rtl_2/MVAU_rtl_2/ap_rst_n]
connect_bd_net [get_bd_pins MVAU_rtl_2/ap_clk] [get_bd_pins MVAU_rtl_2/MVAU_rtl_2/ap_clk]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_2/in0_V] [get_bd_intf_pins MVAU_rtl_2/MVAU_rtl_2/in0_V]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_2/out0_V] [get_bd_intf_pins MVAU_rtl_2/MVAU_rtl_2/out0_V]
save_bd_design
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_20_bz3lb3g9/StreamingFIFO_rtl_20.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_20 StreamingFIFO_rtl_20
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/dwc_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/vpc.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_7_hpwdiisu/StreamingDataWidthConverter_rtl_7.v
create_bd_cell -type module -reference StreamingDataWidthConverter_rtl_7 StreamingDataWidthConverter_rtl_7
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_21_644fomcw/StreamingFIFO_rtl_21.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_21 StreamingFIFO_rtl_21
add_files -norecurse /opt/finn/finn-rtllib/axi/hdl/axilite.sv
add_files -norecurse /opt/finn/finn-rtllib/thresholding/hdl/thresholding_pkg.sv
add_files -norecurse /opt/finn/finn-rtllib/thresholding/hdl/thresholding.sv
add_files -norecurse /opt/finn/finn-rtllib/thresholding/hdl/thresholding_axi.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_Thresholding_rtl_2_uc3cn1xq/Thresholding_rtl_2.v
create_bd_cell -type module -reference Thresholding_rtl_2 Thresholding_rtl_2
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_22_r6n_pun0/StreamingFIFO_rtl_22.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_22 StreamingFIFO_rtl_22
create_bd_cell -type ip -vlnv xilinx.com:hls:Pool_hls_2:1.0 Pool_hls_2
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_23_5v1i33dw/StreamingFIFO_rtl_23.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_23 StreamingFIFO_rtl_23
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/dwc_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/vpc.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_8_5plmom2q/StreamingDataWidthConverter_rtl_8.v
create_bd_cell -type module -reference StreamingDataWidthConverter_rtl_8 StreamingDataWidthConverter_rtl_8
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_24_slxig6xd/StreamingFIFO_rtl_24.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_24 StreamingFIFO_rtl_24
create_bd_cell -type hier MVAU_rtl_3
create_bd_pin -dir I -type clk /MVAU_rtl_3/ap_clk
create_bd_pin -dir I -type rst /MVAU_rtl_3/ap_rst_n
create_bd_intf_pin -mode Master -vlnv xilinx.com:interface:axis_rtl:1.0 /MVAU_rtl_3/out0_V
create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:axis_rtl:1.0 /MVAU_rtl_3/in0_V
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_3_cognzji2/MVAU_rtl_3_wrapper.v
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_pkg.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_vvu_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/replay_buffer.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_vvu_8sx9_dsp58.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/add_multi.sv
create_bd_cell -type hier -reference MVAU_rtl_3 /MVAU_rtl_3/MVAU_rtl_3
connect_bd_net [get_bd_pins MVAU_rtl_3/ap_clk] [get_bd_pins MVAU_rtl_3/MVAU_rtl_3/ap_clk2x]
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_3_cognzji2/MVAU_rtl_3_memstream_wrapper.v
add_files -norecurse /opt/finn/finn-rtllib/axi/hdl/axilite.sv
add_files -norecurse /opt/finn/finn-rtllib/memstream/hdl/memstream_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/memstream/hdl/memstream.sv
create_bd_cell -type hier -reference MVAU_rtl_3_memstream_wrapper /MVAU_rtl_3/MVAU_rtl_3_wstrm
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_3/MVAU_rtl_3_wstrm/m_axis_0] [get_bd_intf_pins MVAU_rtl_3/MVAU_rtl_3/in1_V]
connect_bd_net [get_bd_pins MVAU_rtl_3/ap_rst_n] [get_bd_pins MVAU_rtl_3/MVAU_rtl_3_wstrm/ap_rst_n]
connect_bd_net [get_bd_pins MVAU_rtl_3/ap_clk] [get_bd_pins MVAU_rtl_3/MVAU_rtl_3_wstrm/ap_clk]
connect_bd_net [get_bd_pins MVAU_rtl_3/ap_clk] [get_bd_pins MVAU_rtl_3/MVAU_rtl_3_wstrm/ap_clk2x]
connect_bd_net [get_bd_pins MVAU_rtl_3/ap_rst_n] [get_bd_pins MVAU_rtl_3/MVAU_rtl_3/ap_rst_n]
connect_bd_net [get_bd_pins MVAU_rtl_3/ap_clk] [get_bd_pins MVAU_rtl_3/MVAU_rtl_3/ap_clk]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_3/in0_V] [get_bd_intf_pins MVAU_rtl_3/MVAU_rtl_3/in0_V]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_3/out0_V] [get_bd_intf_pins MVAU_rtl_3/MVAU_rtl_3/out0_V]
save_bd_design
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_25_q81pqgg_/StreamingFIFO_rtl_25.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_25 StreamingFIFO_rtl_25
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/dwc_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/dwc/hdl/vpc.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingDataWidthConverter_rtl_9_dhsosve9/StreamingDataWidthConverter_rtl_9.v
create_bd_cell -type module -reference StreamingDataWidthConverter_rtl_9 StreamingDataWidthConverter_rtl_9
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_26_x16tou38/StreamingFIFO_rtl_26.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_26 StreamingFIFO_rtl_26
add_files -norecurse /opt/finn/finn-rtllib/axi/hdl/axilite.sv
add_files -norecurse /opt/finn/finn-rtllib/thresholding/hdl/thresholding_pkg.sv
add_files -norecurse /opt/finn/finn-rtllib/thresholding/hdl/thresholding.sv
add_files -norecurse /opt/finn/finn-rtllib/thresholding/hdl/thresholding_axi.sv
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_Thresholding_rtl_3_rkdem0yw/Thresholding_rtl_3.v
create_bd_cell -type module -reference Thresholding_rtl_3 Thresholding_rtl_3
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_27_4uxxhxvd/StreamingFIFO_rtl_27.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_27 StreamingFIFO_rtl_27
create_bd_cell -type hier MVAU_rtl_4
create_bd_pin -dir I -type clk /MVAU_rtl_4/ap_clk
create_bd_pin -dir I -type rst /MVAU_rtl_4/ap_rst_n
create_bd_intf_pin -mode Master -vlnv xilinx.com:interface:axis_rtl:1.0 /MVAU_rtl_4/out0_V
create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:axis_rtl:1.0 /MVAU_rtl_4/in0_V
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_4_6e4cz0xw/MVAU_rtl_4_wrapper.v
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_pkg.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_vvu_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/replay_buffer.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/mvu_vvu_8sx9_dsp58.sv
add_files -norecurse /opt/finn/finn-rtllib/mvu/add_multi.sv
create_bd_cell -type hier -reference MVAU_rtl_4 /MVAU_rtl_4/MVAU_rtl_4
connect_bd_net [get_bd_pins MVAU_rtl_4/ap_clk] [get_bd_pins MVAU_rtl_4/MVAU_rtl_4/ap_clk2x]
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_MVAU_rtl_4_6e4cz0xw/MVAU_rtl_4_memstream_wrapper.v
add_files -norecurse /opt/finn/finn-rtllib/axi/hdl/axilite.sv
add_files -norecurse /opt/finn/finn-rtllib/memstream/hdl/memstream_axi.sv
add_files -norecurse /opt/finn/finn-rtllib/memstream/hdl/memstream.sv
create_bd_cell -type hier -reference MVAU_rtl_4_memstream_wrapper /MVAU_rtl_4/MVAU_rtl_4_wstrm
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_4/MVAU_rtl_4_wstrm/m_axis_0] [get_bd_intf_pins MVAU_rtl_4/MVAU_rtl_4/in1_V]
connect_bd_net [get_bd_pins MVAU_rtl_4/ap_rst_n] [get_bd_pins MVAU_rtl_4/MVAU_rtl_4_wstrm/ap_rst_n]
connect_bd_net [get_bd_pins MVAU_rtl_4/ap_clk] [get_bd_pins MVAU_rtl_4/MVAU_rtl_4_wstrm/ap_clk]
connect_bd_net [get_bd_pins MVAU_rtl_4/ap_clk] [get_bd_pins MVAU_rtl_4/MVAU_rtl_4_wstrm/ap_clk2x]
connect_bd_net [get_bd_pins MVAU_rtl_4/ap_rst_n] [get_bd_pins MVAU_rtl_4/MVAU_rtl_4/ap_rst_n]
connect_bd_net [get_bd_pins MVAU_rtl_4/ap_clk] [get_bd_pins MVAU_rtl_4/MVAU_rtl_4/ap_clk]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_4/in0_V] [get_bd_intf_pins MVAU_rtl_4/MVAU_rtl_4/in0_V]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_4/out0_V] [get_bd_intf_pins MVAU_rtl_4/MVAU_rtl_4/out0_V]
save_bd_design
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_28_regjg2cq/StreamingFIFO_rtl_28.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_28 StreamingFIFO_rtl_28
create_bd_cell -type ip -vlnv xilinx.com:hls:ElementwiseAdd_hls_0:1.0 ElementwiseAdd_hls_0
add_files -norecurse /tmp/finn_build/half/code_gen_ipgen_StreamingFIFO_rtl_29_cl70lxrc/StreamingFIFO_rtl_29.v
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo_gauge.sv
add_files -norecurse /opt/finn/finn-rtllib/fifo/hdl/fifo.sv
create_bd_cell -type module -reference StreamingFIFO_rtl_29 StreamingFIFO_rtl_29
add_files -norecurse $::env(FINN_ROOT)/finn-rtllib/sim/hdl/sim_ctrl.v
create_bd_cell -type module -reference sim_ctrl sim_ctrl_0
make_bd_pins_external [get_bd_pins StreamingFIFO_rtl_0/ap_clk]
set_property name ap_clk [get_bd_ports ap_clk_0]
make_bd_pins_external [get_bd_pins StreamingFIFO_rtl_0/ap_rst_n]
set_property name ap_rst_n [get_bd_ports ap_rst_n_0]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins FMPadding_rtl_0/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins FMPadding_rtl_0/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_0/out0_V] [get_bd_intf_pins FMPadding_rtl_0/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_1/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_1/ap_clk]
connect_bd_intf_net [get_bd_intf_pins FMPadding_rtl_0/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_1/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins ConvolutionInputGenerator_rtl_0/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins ConvolutionInputGenerator_rtl_0/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_1/out0_V] [get_bd_intf_pins ConvolutionInputGenerator_rtl_0/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_2/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_2/ap_clk]
connect_bd_intf_net [get_bd_intf_pins ConvolutionInputGenerator_rtl_0/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_2/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingDataWidthConverter_rtl_0/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingDataWidthConverter_rtl_0/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_2/out0_V] [get_bd_intf_pins StreamingDataWidthConverter_rtl_0/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_3/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_3/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingDataWidthConverter_rtl_0/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_3/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins MVAU_rtl_0/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins MVAU_rtl_0/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_3/out0_V] [get_bd_intf_pins MVAU_rtl_0/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_4/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_4/ap_clk]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_0/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_4/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingDataWidthConverter_rtl_1/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingDataWidthConverter_rtl_1/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_4/out0_V] [get_bd_intf_pins StreamingDataWidthConverter_rtl_1/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_5/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_5/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingDataWidthConverter_rtl_1/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_5/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins Thresholding_rtl_0/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins Thresholding_rtl_0/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_5/out0_V] [get_bd_intf_pins Thresholding_rtl_0/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_6/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_6/ap_clk]
connect_bd_intf_net [get_bd_intf_pins Thresholding_rtl_0/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_6/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins Pool_hls_0/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins Pool_hls_0/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_6/out0_V] [get_bd_intf_pins Pool_hls_0/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_7/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_7/ap_clk]
connect_bd_intf_net [get_bd_intf_pins Pool_hls_0/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_7/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingDataWidthConverter_rtl_2/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingDataWidthConverter_rtl_2/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_7/out0_V] [get_bd_intf_pins StreamingDataWidthConverter_rtl_2/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_8/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_8/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingDataWidthConverter_rtl_2/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_8/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins FMPadding_rtl_1/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins FMPadding_rtl_1/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_8/out0_V] [get_bd_intf_pins FMPadding_rtl_1/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_9/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_9/ap_clk]
connect_bd_intf_net [get_bd_intf_pins FMPadding_rtl_1/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_9/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins ConvolutionInputGenerator_rtl_1/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins ConvolutionInputGenerator_rtl_1/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_9/out0_V] [get_bd_intf_pins ConvolutionInputGenerator_rtl_1/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_10/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_10/ap_clk]
connect_bd_intf_net [get_bd_intf_pins ConvolutionInputGenerator_rtl_1/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_10/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingDataWidthConverter_rtl_3/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingDataWidthConverter_rtl_3/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_10/out0_V] [get_bd_intf_pins StreamingDataWidthConverter_rtl_3/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_11/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_11/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingDataWidthConverter_rtl_3/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_11/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins MVAU_rtl_1/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins MVAU_rtl_1/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_11/out0_V] [get_bd_intf_pins MVAU_rtl_1/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_12/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_12/ap_clk]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_1/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_12/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingDataWidthConverter_rtl_4/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingDataWidthConverter_rtl_4/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_12/out0_V] [get_bd_intf_pins StreamingDataWidthConverter_rtl_4/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_13/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_13/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingDataWidthConverter_rtl_4/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_13/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins Thresholding_rtl_1/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins Thresholding_rtl_1/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_13/out0_V] [get_bd_intf_pins Thresholding_rtl_1/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_14/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_14/ap_clk]
connect_bd_intf_net [get_bd_intf_pins Thresholding_rtl_1/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_14/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins Pool_hls_1/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins Pool_hls_1/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_14/out0_V] [get_bd_intf_pins Pool_hls_1/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_15/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_15/ap_clk]
connect_bd_intf_net [get_bd_intf_pins Pool_hls_1/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_15/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingDataWidthConverter_rtl_5/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingDataWidthConverter_rtl_5/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_15/out0_V] [get_bd_intf_pins StreamingDataWidthConverter_rtl_5/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_16/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_16/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingDataWidthConverter_rtl_5/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_16/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins FMPadding_rtl_2/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins FMPadding_rtl_2/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_16/out0_V] [get_bd_intf_pins FMPadding_rtl_2/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_17/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_17/ap_clk]
connect_bd_intf_net [get_bd_intf_pins FMPadding_rtl_2/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_17/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins ConvolutionInputGenerator_rtl_2/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins ConvolutionInputGenerator_rtl_2/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_17/out0_V] [get_bd_intf_pins ConvolutionInputGenerator_rtl_2/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_18/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_18/ap_clk]
connect_bd_intf_net [get_bd_intf_pins ConvolutionInputGenerator_rtl_2/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_18/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingDataWidthConverter_rtl_6/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingDataWidthConverter_rtl_6/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_18/out0_V] [get_bd_intf_pins StreamingDataWidthConverter_rtl_6/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_19/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_19/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingDataWidthConverter_rtl_6/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_19/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins MVAU_rtl_2/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins MVAU_rtl_2/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_19/out0_V] [get_bd_intf_pins MVAU_rtl_2/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_20/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_20/ap_clk]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_2/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_20/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingDataWidthConverter_rtl_7/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingDataWidthConverter_rtl_7/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_20/out0_V] [get_bd_intf_pins StreamingDataWidthConverter_rtl_7/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_21/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_21/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingDataWidthConverter_rtl_7/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_21/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins Thresholding_rtl_2/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins Thresholding_rtl_2/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_21/out0_V] [get_bd_intf_pins Thresholding_rtl_2/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_22/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_22/ap_clk]
connect_bd_intf_net [get_bd_intf_pins Thresholding_rtl_2/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_22/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins Pool_hls_2/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins Pool_hls_2/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_22/out0_V] [get_bd_intf_pins Pool_hls_2/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_23/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_23/ap_clk]
connect_bd_intf_net [get_bd_intf_pins Pool_hls_2/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_23/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingDataWidthConverter_rtl_8/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingDataWidthConverter_rtl_8/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_23/out0_V] [get_bd_intf_pins StreamingDataWidthConverter_rtl_8/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_24/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_24/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingDataWidthConverter_rtl_8/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_24/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins MVAU_rtl_3/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins MVAU_rtl_3/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_24/out0_V] [get_bd_intf_pins MVAU_rtl_3/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_25/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_25/ap_clk]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_3/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_25/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingDataWidthConverter_rtl_9/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingDataWidthConverter_rtl_9/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_25/out0_V] [get_bd_intf_pins StreamingDataWidthConverter_rtl_9/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_26/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_26/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingDataWidthConverter_rtl_9/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_26/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins Thresholding_rtl_3/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins Thresholding_rtl_3/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_26/out0_V] [get_bd_intf_pins Thresholding_rtl_3/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_27/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_27/ap_clk]
connect_bd_intf_net [get_bd_intf_pins Thresholding_rtl_3/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_27/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins MVAU_rtl_4/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins MVAU_rtl_4/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_27/out0_V] [get_bd_intf_pins MVAU_rtl_4/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_28/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_28/ap_clk]
connect_bd_intf_net [get_bd_intf_pins MVAU_rtl_4/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_28/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins ElementwiseAdd_hls_0/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins ElementwiseAdd_hls_0/ap_clk]
connect_bd_intf_net [get_bd_intf_pins StreamingFIFO_rtl_28/out0_V] [get_bd_intf_pins ElementwiseAdd_hls_0/in0_V]
connect_bd_net [get_bd_ports ap_rst_n] [get_bd_pins StreamingFIFO_rtl_29/ap_rst_n]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins StreamingFIFO_rtl_29/ap_clk]
connect_bd_intf_net [get_bd_intf_pins ElementwiseAdd_hls_0/out0_V] [get_bd_intf_pins StreamingFIFO_rtl_29/in0_V]
make_bd_intf_pins_external [get_bd_intf_pins StreamingFIFO_rtl_0/in0_V]
set_property name s_axis_0 [get_bd_intf_ports in0_V_0]
make_bd_intf_pins_external [get_bd_intf_pins StreamingFIFO_rtl_29/out0_V]
set_property name m_axis_0 [get_bd_intf_ports out0_V_0]
connect_bd_net [get_bd_ports ap_clk] [get_bd_pins sim_ctrl_0/ap_clk]
make_bd_pins_external [get_bd_pins sim_ctrl_0/sim_finish]
set_property name sim_finish [get_bd_ports sim_finish_0]
set_property CONFIG.FREQ_HZ 200000000 [get_bd_ports /ap_clk]
save_bd_design
validate_bd_design
save_bd_design
make_wrapper -files [get_files /tmp/finn_build/vivado_stitch_proj_23xdx5ut/finn_vivado_stitch_proj.srcs/sources_1/bd/finn_design/finn_design.bd] -top
add_files -norecurse /tmp/finn_build/vivado_stitch_proj_23xdx5ut/finn_vivado_stitch_proj.srcs/sources_1/bd/finn_design/hdl/finn_design_wrapper.v
set_property top finn_design_wrapper [current_fileset]
ipx::package_project -root_dir /tmp/finn_build/vivado_stitch_proj_23xdx5ut/ip -vendor xilinx_finn -library finn -taxonomy /UserIP -module finn_design -import_files
set_property ipi_drc {ignore_freq_hz true} [ipx::current_core]
set_property core_revision 2 [ipx::find_open_core xilinx_finn:finn:finn_design:1.0]
ipx::create_xgui_files [ipx::find_open_core xilinx_finn:finn:finn_design:1.0]
set_property value_resolve_type user [ipx::get_bus_parameters -of [ipx::get_bus_interfaces -of [ipx::current_core ]]]
file mkdir ip/constrs
set xdc_group [ipx::get_file_groups -quiet xilinx_implementation -of_objects [ipx::current_core]]
if {$xdc_group eq ""} { set xdc_group [ipx::add_file_group xilinx_implementation [ipx::current_core]] }
file copy -force /tmp/finn_build/vivado_stitch_proj_23xdx5ut/constrs/thresholding.xdc ip/constrs/thresholding.xdc
set f [ipx::add_file constrs/thresholding.xdc $xdc_group]
set_property type xdc $f
set_property SCOPED_TO_REF thresholding $f
set_property USED_IN implementation $f

set core [ipx::current_core]

# Add rudimentary driver
file copy -force data ip/
set file_group [ipx::add_file_group -type software_driver {} $core]
set_property type mdd       [ipx::add_file data/finn_design.mdd $file_group]
set_property type tclSource [ipx::add_file data/finn_design.tcl $file_group]

# Remove all XCI references to subcores
set impl_files [ipx::get_file_groups xilinx_implementation -of $core]
foreach xci [ipx::get_files -of $impl_files {*.xci}] {
    ipx::remove_file [get_property NAME $xci] $impl_files
}

# Construct a single flat memory map for each AXI-lite interface port
foreach port [get_bd_intf_ports -filter {CONFIG.PROTOCOL==AXI4LITE}] {
    set pin $port
    set awidth ""
    while { $awidth == "" } {
        set pins [get_bd_intf_pins -of [get_bd_intf_nets -boundary_type lower -of $pin]]
        set kill [lsearch $pins $pin]
        if { $kill >= 0 } { set pins [lreplace $pins $kill $kill] }
        if { [llength $pins] != 1 } { break }
        set pin [lindex $pins 0]
        set awidth [get_property CONFIG.ADDR_WIDTH $pin]
    }
    if { $awidth == "" } {
       puts "CRITICAL WARNING: Unable to construct address map for $port."
    } {
       set range [expr 2**$awidth]
       set range [expr $range < 4096 ? 4096 : $range]
       puts "INFO: Building address map for $port: 0+:$range"
       set name [get_property NAME $port]
       set addr_block [ipx::add_address_block Reg0 [ipx::add_memory_map $name $core]]
       set_property range $range $addr_block
       set_property slave_memory_map_ref $name [ipx::get_bus_interfaces $name -of $core]
    }
}

# Finalize and Save
ipx::update_checksums $core
ipx::save_core $core

# Remove stale subcore references from component.xml
file rename -force ip/component.xml ip/component.bak
set ifile [open ip/component.bak r]
set ofile [open ip/component.xml w]
set buf [list]
set kill 0
while { [eof $ifile] != 1 } {
    gets $ifile line
    if { [string match {*<spirit:fileSet>*} $line] == 1 } {
        foreach l $buf { puts $ofile $l }
        set buf [list $line]
    } elseif { [llength $buf] > 0 } {
        lappend buf $line

        if { [string match {*</spirit:fileSet>*} $line] == 1 } {
            if { $kill == 0 } { foreach l $buf { puts $ofile $l } }
            set buf [list]
            set kill 0
        } elseif { [string match {*<xilinx:subCoreRef>*} $line] == 1 } {
            set kill 1
        }
    } else {
        puts $ofile $line
    }
}
close $ifile
close $ofile

set all_v_files [get_files -filter {USED_IN_SYNTHESIS == 1 && (FILE_TYPE == Verilog || FILE_TYPE == SystemVerilog || FILE_TYPE == "Verilog Header" || FILE_TYPE == VHDL || FILE_TYPE == XCI)}]
set fp [open /tmp/finn_build/vivado_stitch_proj_23xdx5ut/all_verilog_srcs.txt w]
foreach vf $all_v_files {puts $fp $vf}
close $fp
