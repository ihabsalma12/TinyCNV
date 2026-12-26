/****************************************************************************
 * Copyright Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: BSD-3-Clause
 *
 * @brief	AXI-Stream top of the pad core, filled in by finn.util.pad.
 ***************************************************************************/

module FMPadding_rtl_1 #(
    parameter FOLD_WIDTH = 16 * 4,
    parameter AXI_WIDTH = ((FOLD_WIDTH + 7) / 8) * 8
)(
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 ap_clk CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF in0_V:out0_V, ASSOCIATED_RESET ap_rst_n" *)
    input ap_clk,
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
    input ap_rst_n,

    output in0_V_TREADY,
    input in0_V_TVALID,
    input [AXI_WIDTH-1:0] in0_V_TDATA,

    input out0_V_TREADY,
    output out0_V_TVALID,
    output [AXI_WIDTH-1:0] out0_V_TDATA
);

    localparam [64-1:0] TOKENS_W = 0;
    localparam [64-1:0] TOKENS_E = 0;

    wire [FOLD_WIDTH-1:0] core_out;
    assign out0_V_TDATA = core_out;  // zero-extended to the byte-aligned stream

    pad #(
        .C(16),
        .PE(16),
        .W(4),
        .IH(16),
        .IW(16),
        .PAD_N(1),
        .PAD_S(1),
        .PAD_W(1),
        .PAD_E(1),
        .EAGER(1),
        .TOKENS(0),
        .TOKENS_W(TOKENS_W),
        .TOKENS_E(TOKENS_E)
    ) impl (
        .clk(ap_clk),
        .rst(!ap_rst_n),
        .irdy(in0_V_TREADY),
        .ivld(in0_V_TVALID),
        .idat(in0_V_TDATA[FOLD_WIDTH-1:0]),
        .ordy(out0_V_TREADY),
        .ovld(out0_V_TVALID),
        .odat(core_out)
    );

endmodule
