// Stage 2: Conv1 on the reconfigurable array in mode 0 (one 32x32 sub-array, whole image at once).
//
// Memories (contents straight from export/weights, no repacking):
//   image  : 3 planes x 32 rows, one 32-pixel row (256 bits) per word; written byte by byte through
//            ld_* while idle (flat index c*1024 + y*32 + x, as the other designs), read one row per cycle
//   weights: conv1_w.mem   [M=16][C=3][3][3], 4-bit signed
//   thresh.: conv1_thr.mem [16][15] int32, conv1_dir.mem [16]
// Schedule (cycles counted from start to done):
//   LOAD0  32 cycles: rows of plane 0 into the array's next-plane buffer
//   RUN    for c = 0..2: for m = 0..15: for (r, s): one MAC cycle (all 1,024 PEs, weight W[m][c][r][s],
//          accumulator m). The first issue of each plane swaps the buffers; plane c+1 loads under the
//          first 32 MACs of plane c. Weights come from a synchronous ROM, so MAC controls are delayed
//          one cycle behind the issue counters.
//   FLUSH  1 cycle: the last MAC
//   DRAIN  for m = 0..15: 8 cycles, each 2 pooled rows = 32 pooled sums (max of each 2x2 window; dir is
//          0 for every Conv1 channel of the trained model, but the array honours dir) -> 32 requantisers
//          (15 thresholds of channel m) -> 4-bit outputs into out_mem[m][py][px]
// Debug taps for the testbench: dr_* = one drain cycle (channel, pooled row pair, 32 outputs).
// Mutations: MUT_GT (requantiser uses acc > T instead of acc >= T), MUT_WT (kernel transposed:
// W[m][c][s][r] instead of W[m][c][r][s]).
module rc_conv1 #(
  parameter string WDIR = "export/weights"
) (
  input  logic        clk,
  input  logic        rst,
  input  logic        ld_en,
  input  logic [11:0] ld_addr,
  input  logic [7:0]  ld_data,
  input  logic        start,
  output logic        done,
  output logic [31:0] cycles,
  output logic        dr_valid,
  output logic [3:0]  dr_m,
  output logic [3:0]  dr_py0,                    // first of the two pooled rows (0, 2, ..., 14)
  output logic [1:0][15:0][3:0] dr_q,            // [row in pair][px]
  output logic        acc_valid,                 // first drain cycle of channel dr_m:
  output logic signed [31:0][31:0][31:0] acc_all //   all 1,024 accumulators of that channel
);
  localparam int N = 32, M = 16, C = 3;

  // ------------------------------------------------------------ memories
  logic [255:0]      img [C*N];
  logic [3:0]        wrom [M*C*9];
  logic signed [31:0] trom [M*15];
  logic [3:0]        drom [M];
  initial begin
    $readmemh({WDIR, "/conv1_w.mem"}, wrom);
    $readmemh({WDIR, "/conv1_thr.mem"}, trom);
    $readmemh({WDIR, "/conv1_dir.mem"}, drom);
  end
  logic loading;
  always_ff @(posedge clk)
    if (ld_en && loading) img[{ld_addr[11:10], ld_addr[9:5]}][{ld_addr[4:0], 3'b000} +: 8] <= ld_data;

  // ------------------------------------------------------------ control
  typedef enum logic [2:0] {S_IDLE, S_LOAD0, S_RUN, S_FLUSH, S_DRAIN, S_DONE} st_t;
  st_t state;
  assign loading = (state == S_IDLE || state == S_DONE);
  logic [1:0] c, r, s;
  logic [3:0] m;
  logic [5:0] lrow;          // plane-load row counter, 32 = finished
  logic [1:0] lc;            // plane being loaded
  logic [2:0] dq;            // drain step within a channel (2 pooled rows each)
  logic [31:0] cyc;

  // plane loading into the next-plane buffer
  logic        a_ld_en;
  logic [4:0]  a_ld_row;
  logic [N-1:0][7:0] a_ld_data;
  always_comb begin
    a_ld_en  = (state == S_LOAD0 || state == S_RUN) && lrow < 32 && lc < 2'(C);
    a_ld_row = lrow[4:0];
    for (int x = 0; x < N; x++) a_ld_data[x] = img[int'(lc) * N + int'(lrow[4:0])][x*8 +: 8];
  end

  // issue: weight address now, MAC controls one cycle later (synchronous weight ROM)
  logic       issue;
  assign issue = (state == S_RUN);
  logic [3:0] w_q;
  logic       mac_d, first_d;
  logic [1:0] r_d, s_d;
  logic [3:0] m_d;
  always_ff @(posedge clk) begin
`ifdef MUT_WT
    w_q <= wrom[(int'(m) * C + int'(c)) * 9 + int'(s) * 3 + int'(r)];
`else
    w_q <= wrom[(int'(m) * C + int'(c)) * 9 + int'(r) * 3 + int'(s)];
`endif
    mac_d   <= issue;
    first_d <= issue && c == 0 && r == 0 && s == 0;
    r_d <= r; s_d <= s; m_d <= m;
  end
  logic swap;
  assign swap = issue && m == 0 && r == 0 && s == 0;    // first issue of every plane

  // ------------------------------------------------------------ the array (mode 0)
  logic signed [15:0][3:0] w_sub;
  always_comb begin w_sub = '0; w_sub[0] = w_q; end
  logic [3:0] rd_idx;
  assign rd_idx = m;                                    // during DRAIN, m is the channel drained
  logic [15:0] dir_sub;
  always_comb begin dir_sub = '0; dir_sub[0] = drom[m][0]; end
  logic signed [15:0][15:0][31:0] pool_acc;
  rc_array #(.N(N), .NACC(16), .AW(32)) u_arr (
    .clk, .mode(2'd0), .ld_en(a_ld_en), .ld_raw(1'b0), .ld_row(a_ld_row), .ld_data(a_ld_data),
    .swap, .mac_en(mac_d), .first(first_d), .r(r_d), .s(s_d), .idx(m_d),
    .w_sub, .rd_idx, .dir_sub, .pool_acc, .acc_all);

  // ------------------------------------------------------------ 32 requantisers
  function automatic logic [3:0] requant(input logic signed [31:0] a, input logic [3:0] ch);
    logic [4:0] n = 0;
    for (int k = 0; k < 15; k++) begin
      logic signed [31:0] t = trom[int'(ch) * 15 + k];
`ifdef MUT_GT
      n += (drom[ch][0] ? (a <= t) : (a > t)) ? 5'd1 : 5'd0;
`else
      n += (drom[ch][0] ? (a <= t) : (a >= t)) ? 5'd1 : 5'd0;
`endif
    end
    return n[3:0];
  endfunction
  logic [1:0][15:0][3:0] q;
  always_comb
    for (int i = 0; i < 2; i++)
      for (int px = 0; px < 16; px++) q[i][px] = requant(pool_acc[2*int'(dq) + i][px], m);
  logic [3:0] out_mem [M][16][16];                      // pooled Conv1 output (next layer's input)
  always_ff @(posedge clk)
    if (state == S_DRAIN)
      for (int i = 0; i < 2; i++)
        for (int px = 0; px < 16; px++) out_mem[m][2*dq + 3'(i)][px] <= q[i][px];

  // ------------------------------------------------------------ FSM
  always_ff @(posedge clk) begin
    if (rst) begin
      state <= S_IDLE; done <= 1'b0; cyc <= '0; cycles <= '0;
      c <= '0; m <= '0; r <= '0; s <= '0; lrow <= '0; lc <= '0; dq <= '0;
    end else begin
      if (state != S_IDLE && state != S_DONE) cyc <= cyc + 1;
      if (a_ld_en) lrow <= lrow + 1;
      case (state)
        S_IDLE, S_DONE: if (start) begin
          state <= S_LOAD0; done <= 1'b0; cyc <= '0;
          c <= '0; m <= '0; r <= '0; s <= '0; lrow <= '0; lc <= '0; dq <= '0;
        end
        S_LOAD0: if (lrow == 6'd31) begin state <= S_RUN; lc <= 2'd1; lrow <= '0; end
        S_RUN: begin
          if (s != 2) s <= s + 1;
          else begin
            s <= '0;
            if (r != 2) r <= r + 1;
            else begin
              r <= '0;
              if (m != 4'(M - 1)) m <= m + 1;
              else begin
                m <= '0;
                if (c == 2'(C - 1)) state <= S_FLUSH;
                else begin c <= c + 1; lc <= lc + 1; lrow <= '0; end
              end
            end
          end
        end
        S_FLUSH: begin state <= S_DRAIN; m <= '0; dq <= '0; end
        S_DRAIN: begin
          if (dq != 3'd7) dq <= dq + 1;
          else begin
            dq <= '0;
            if (m == 4'(M - 1)) begin state <= S_DONE; done <= 1'b1; cycles <= cyc + 1; end
            else m <= m + 1;
          end
        end
        default: state <= S_IDLE;
      endcase
    end
  end

  assign dr_valid  = (state == S_DRAIN);
  assign dr_m      = m;
  assign dr_py0    = {dq, 1'b0};
  assign dr_q      = q;
  assign acc_valid = (state == S_DRAIN) && dq == 0;
endmodule
