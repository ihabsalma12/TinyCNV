// Track C: ROWS x COLS output-stationary array built from ROWS/2 x COLS packed PE pairs.
// Same ports and same cycle behaviour as pe_array.sv, so tinycnv_top drives either one;
// 64 MACs per cycle from 32 DSP48E2 slices instead of 64.
// Pair p in column j computes rows 2p (w[2p]) and 2p+1 (w[2p+1]) with the shared a[j].
module pe_array_packed #(
  parameter int ROWS = 8,
  parameter int COLS = 8,
  parameter int K    = 21,
  parameter bit ZERO_GATE = 1'b0
) (
  input  logic                          clk,
  input  logic                          en,
  input  logic                          first,
  input  logic signed [ROWS-1:0][3:0]   w,
  input  logic        [COLS-1:0][7:0]   a,
  output logic signed [ROWS-1:0][COLS-1:0][31:0] acc
);
`ifndef SYNTHESIS
  if (ROWS % 2 != 0) begin : g_bad_rows
    $error("pe_array_packed: ROWS must be even");
  end
`endif
  for (genvar pi = 0; pi < ROWS / 2; pi++) begin : g_pair
    for (genvar j = 0; j < COLS; j++) begin : g_col
      pe_pair #(.K(K), .ZERO_GATE(ZERO_GATE)) u_pp (
        .clk(clk), .en(en), .first(first),
        .w_lo(w[2 * pi]), .w_hi(w[2 * pi + 1]), .a(a[j]),
        .acc_lo(acc[2 * pi][j]), .acc_hi(acc[2 * pi + 1][j])
      );
    end
  end
endmodule
