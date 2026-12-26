// NOT FINN output: these modules replace the four blocks that Vitis HLS would produce.
module Pool_hls_0(input ap_clk, input ap_rst_n, input [31:0] in0_V_TDATA, input in0_V_TVALID, output in0_V_TREADY, output [31:0] out0_V_TDATA, output out0_V_TVALID, input out0_V_TREADY);
  maxpool2x2_standin #(.W(32), .CF(2), .PE(8)) core(.*);
endmodule
module Pool_hls_1(input ap_clk, input ap_rst_n, input [15:0] in0_V_TDATA, input in0_V_TVALID, output in0_V_TREADY, output [15:0] out0_V_TDATA, output out0_V_TVALID, input out0_V_TREADY);
  maxpool2x2_standin #(.W(16), .CF(8), .PE(4)) core(.*);
endmodule
module Pool_hls_2(input ap_clk, input ap_rst_n, input [7:0] in0_V_TDATA, input in0_V_TVALID, output in0_V_TREADY, output [7:0] out0_V_TDATA, output out0_V_TVALID, input out0_V_TREADY);
  maxpool2x2_standin #(.W(8), .CF(32), .PE(2)) core(.*);
endmodule
module ElementwiseAdd_hls_0(input ap_clk, input ap_rst_n, input [15:0] in0_V_TDATA, input in0_V_TVALID, output in0_V_TREADY, output [15:0] out0_V_TDATA, output out0_V_TVALID, input out0_V_TREADY);
  biasadd_standin #(.N(10), .IB(12), .OB(13), .INIT_FILE("@MEMDIR@/bias.mem")) core(.*);
endmodule
