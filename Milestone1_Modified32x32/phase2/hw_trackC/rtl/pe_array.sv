// ROWS x COLS output-stationary PE array.
// Row i receives weight w[i] (one output channel per row); column j receives activation
// a[j] (one output pixel per column). PE(i,j) computes acc[i][j] += w[i] * a[j].
module pe_array #(
  parameter int ROWS = 8,
  parameter int COLS = 8,
  parameter bit ZERO_GATE = 1'b0
) (
  input  logic                          clk,
  input  logic                          en,
  input  logic                          first,
  input  logic signed [ROWS-1:0][3:0]   w,
  input  logic        [COLS-1:0][7:0]   a,
  output logic signed [ROWS-1:0][COLS-1:0][31:0] acc
);
  for (genvar i = 0; i < ROWS; i++) begin : g_row
    for (genvar j = 0; j < COLS; j++) begin : g_col
      pe #(.ZERO_GATE(ZERO_GATE)) u_pe (
        .clk(clk), .en(en), .first(first), .w(w[i]), .a(a[j]), .acc(acc[i][j])
      );
    end
  end
endmodule
