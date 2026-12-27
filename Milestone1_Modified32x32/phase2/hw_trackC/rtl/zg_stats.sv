// Zero-operand statistics for the PE array (Track A instrumentation).
// Counts, per layer, every PE slot (one PE for one cycle with en = 1) in these classes:
//   en_cnt    : all enabled PE slots                         (= compute cycles x ROWS x COLS)
//   real_cnt  : slots that compute a MAC of the network      (real output channel and pixel)
//   pad0_cnt  : real slots whose activation is a zero-padding value (conv borders)
//   data0_cnt : real slots whose activation is a stored zero (ReLU / quantiser zero)
//   wz_cnt    : real slots with a != 0 but w == 0 (what a weight-side gate would add)
//   gated_cnt : all enabled slots with a == 0 = exactly what pe.sv skips when ZERO_GATE = 1
// Counters clear on start. Synthesis builds leave this module out (tinycnv_top STATS = 0).
module zg_stats #(
  parameter int ROWS = 8,
  parameter int COLS = 8,
  parameter int NL   = 5
) (
  input  logic                        clk,
  input  logic                        start,
  input  logic                        v,          // PE array enable (stage 1)
  input  logic [2:0]                  layer,      // layer of the operands (stage 1)
  input  logic [ROWS-1:0]             rowv,       // row i maps to a real output channel
  input  logic [COLS-1:0]             colv,       // column j maps to a real output pixel
  input  logic [COLS-1:0]             mask,       // 0: activation is a padding zero
  input  logic [COLS-1:0][7:0]        a,
  input  logic signed [ROWS-1:0][3:0] w,
  output logic [NL-1:0][31:0]         en_cnt, real_cnt, pad0_cnt, data0_cnt, wz_cnt, gated_cnt
);
  localparam int CW = $clog2(ROWS * COLS + 1);
  logic [CW-1:0] n_real, n_pad0, n_data0, n_wz, n_gated;

  always_comb begin
    n_real = '0; n_pad0 = '0; n_data0 = '0; n_wz = '0; n_gated = '0;
    for (int i = 0; i < ROWS; i++) begin
      for (int jj = 0; jj < COLS; jj++) begin
        logic rl, az;
        rl = rowv[i] && colv[jj];
        az = (a[jj] == 8'd0);
        n_real  = n_real  + CW'(rl);
        n_pad0  = n_pad0  + CW'(rl && !mask[jj]);
        n_data0 = n_data0 + CW'(rl && mask[jj] && az);
        n_wz    = n_wz    + CW'(rl && !az && (w[i] == 4'sd0));
        n_gated = n_gated + CW'(az);
      end
    end
  end

  always_ff @(posedge clk) begin
    if (start) begin
      en_cnt <= '0; real_cnt <= '0; pad0_cnt <= '0; data0_cnt <= '0; wz_cnt <= '0; gated_cnt <= '0;
    end else if (v) begin
      en_cnt[layer]    <= en_cnt[layer]    + 32'(ROWS * COLS);
      real_cnt[layer]  <= real_cnt[layer]  + 32'(n_real);
      pad0_cnt[layer]  <= pad0_cnt[layer]  + 32'(n_pad0);
      data0_cnt[layer] <= data0_cnt[layer] + 32'(n_data0);
      wz_cnt[layer]    <= wz_cnt[layer]    + 32'(n_wz);
      gated_cnt[layer] <= gated_cnt[layer] + 32'(n_gated);
    end
  end
endmodule
