// The whole TinyCNV network on the reconfigurable 32x32 array, written for synthesis.
//
//   layer  array mode           sub-arrays   channels per sub-array   plane row
//   conv1  0: 1 x 32x32 pixels   1            16                       32 pixels (image)
//   conv2  1: 4 x 16x16 pixels   4            8                        16 pixels (conv1 output)
//   conv3  2: 16 x 8x8 pixels    16           4                        8 pixels  (conv2 output)
//   fc1    64 outputs x FCK inputs per cycle (1,024 / FCK cycles)
//   fc2    10 lanes of the same unit (64 / FCK cycles), + bias, argmax (lowest index on ties)
//
// Conv layer schedule: LOAD0 (H cycles: plane 0) -> RUN (for c, for j < MPER, for r, s: one MAC
// cycle on all 1,024 PEs; the next plane loads underneath) -> FLUSH (1) -> DRAIN (for j < MPER:
// 8 cycles of 2 pooled rows = 32 pooled sums -> 32 requantisers). Cycles per image: 4,129 with
// FCK = 1, 3,313 with FCK = 4 (the un-pipelined version took 4,111).
// Pipeline: weight ROM -> 2 distribution stages (rc_array) -> operand registers -> product register -> accumulate;
// drain = 2 distribution stages for the read index -> 2 row-select stages -> pool -> requantise;
// FC = ROM -> sum of FCK products -> accumulate; argmax = one compare per cycle.
// Sub-array k computes output channels k * MPER + j in accumulator j.
//
// Memories (every one has a single write port, so Vivado can map it to RAM; files from
// scripts/pack_rc.py in MDIR):
//   img        two images (ping-pong) of 96 rows x 256 bits, LUT RAM, written by the row port, read by the loader
//   wb0..wb15  weight bank per sub-array, 2,736 x 4 bits, synchronous read (block RAM)
//   fm1e/fm1o  conv1 output, even / odd rows: [channel * 8 + row / 2] x 64 bits (16 pixels)
//   fm2b0..3   conv2 output, bank = (row parity, channel bit 3): [channel * 4 + row / 2] x 32 bits
//   fm3        conv3 output, 64 x 4 x 4 registers (read one value per cycle by FC1)
//   thr0..3    thresholds for drain column group g (pooled columns 4g..4g+3), 48 x 301 bits
//   fc1_k*, fc2_k*   FCK banks of (1,024 / FCK) x 256 bits and (64 / FCK) x 40 bits, synchronous read
// Widths: array accumulators AW = 17 bits, thresholds and the FC accumulators TW = 20 bits. The
// worst-case sums fit (conv1 27*7*255 = 48,195 < 2^16; fc1 1,024*7*15 = 107,520 < 2^19), and
// pack_rc.py clamps thresholds to 20 bits, which leaves every compare unchanged.
// The image loads before start, one 32-byte row per cycle (ldw_*, 96 cycles), not counted in `cycles`.
// Mutations: MUT_BANK (every sub-array reads bank 0), MUT_LANE (every drain column group uses
// group 0's thresholds), MUT_FMAP (conv2 outputs written to the wrong channel half).
module rc_rom #(
  parameter int    WIDTH = 4,
  parameter int    DEPTH = 1024,
  parameter string FILE  = ""
) (
  input  logic                     clk,
  input  logic [$clog2(DEPTH)-1:0] addr,
  output logic [WIDTH-1:0]         dout
);
  (* rom_style = "block" *) logic [WIDTH-1:0] mem [DEPTH];
  initial $readmemh(FILE, mem);
  always_ff @(posedge clk) dout <= mem[addr];
endmodule

module rc_top #(
  parameter string MDIR = "mem",
  parameter int    AW   = 17,
  parameter int    TW   = 20,
  parameter int    FCK  = 4,                     // FC inputs per cycle (1, 2 or 4): 64 * FCK multipliers
  parameter int    MULT = 2                      // PE multipliers: 0 LUT, 1 one DSP per PE, 2 one DSP per two PEs
) (
  input  logic        clk,
  input  logic        rst,
  input  logic        ldw_en,                    // row load: one 32-pixel row (32 bytes) per cycle
  input  logic        ldw_bank,                  // image buffer to write (ping-pong)
  input  logic        img_bank,                  // image buffer to compute from, sampled at start
  input  logic [6:0]  ldw_row,                   // plane * 32 + y
  input  logic [255:0] ldw_data,                 // byte x at bits x*8 +: 8
  input  logic        start,
  output logic        done,
  output logic [3:0]  pred,
  output logic [31:0] cycles,
  output logic [4:0][31:0] layer_cycles,
  // verification taps (left unconnected for synthesis, so Vivado removes what only they use)
  output logic        dr_valid,
  output logic [1:0]  dr_layer,
  output logic [3:0]  dr_j,
  output logic [3:0]  dr_py0,
  output logic [1:0][15:0][3:0] dr_q,
  output logic        acc_valid,
  output logic signed [31:0][31:0][31:0] acc_all,
  output logic        fc1_valid,
  output logic signed [63:0][31:0] fc1_acc,
  output logic [63:0][3:0] fc1_act,
  output logic        fc2_valid,
  output logic signed [9:0][31:0] logits
);
  localparam int N = 32;
  localparam int WB_DEPTH = 2736;
  localparam string WBF [16] = '{"/wb0.mem", "/wb1.mem", "/wb2.mem", "/wb3.mem", "/wb4.mem", "/wb5.mem",
                                 "/wb6.mem", "/wb7.mem", "/wb8.mem", "/wb9.mem", "/wb10.mem", "/wb11.mem",
                                 "/wb12.mem", "/wb13.mem", "/wb14.mem", "/wb15.mem"};
  localparam string THF [4] = '{"/thr0.mem", "/thr1.mem", "/thr2.mem", "/thr3.mem"};

  // ------------------------------------------------------------ control state
  typedef enum logic [3:0] {S_IDLE, S_LOAD0, S_RUN, S_FLUSH, S_DRAIN, S_FC1, S_FC1F, S_FC1Q,
                            S_FC2, S_FC2F, S_FC2Q, S_AMAX, S_DONE} st_t;
  st_t state;
  logic loading;
  assign loading = (state == S_IDLE || state == S_DONE);

  logic [1:0]  L;                        // conv layer 0..2
  logic [5:0]  c;                        // input channel
  logic [3:0]  j;                        // accumulator / channel within a sub-array
  logic [1:0]  r, s;
  logic [5:0]  lrow;                     // plane-load row
  logic [5:0]  lc;                       // plane being loaded
  logic [2:0]  dq;                       // drain step (pooled rows 2dq, 2dq+1)
  logic [10:0] fc;                       // FC input index
  logic [31:0] cyc, lstart;
  logic [1:0]  fl;                       // flush counter (pipeline depth)
  logic [3:0]  ak;                       // argmax step

  int H, C, MPER;
  logic [1:0] mode;
  always_comb begin
    mode = L;
    H    = N >> L;
    C    = (L == 0) ? 3 : (L == 1) ? 16 : 32;
    MPER = 16 >> L;
  end

  // ------------------------------------------------------------ image (LUT RAM)
  (* ram_style = "distributed" *) logic [255:0] img [256];     // two images
  logic bank_q;
  always_ff @(posedge clk) if (start && loading) bank_q <= img_bank;
  always_ff @(posedge clk) if (ldw_en) img[{ldw_bank, ldw_row}] <= ldw_data;

  // ------------------------------------------------------------ drain outputs (defined below)
  logic [1:0][15:0][3:0] q;
  logic drain;                           // drain step issued (stage D0)
  assign drain = (state == S_DRAIN);
  // Drain pipeline: the read index j reaches the PEs in D2 (two stages inside rc_array), D3: 4 rows picked in
  // each block row, D4: block row picked, D5: pooled sums, written into the feature maps.
  logic       v1, v2, v3, v4, v5;
  logic [1:0] L1, L2, L3, L4, L5;
  logic [3:0] j1, j2, j3, j4, j5;
  logic [2:0] dq1, dq2, dq3, dq4, dq5;
  always_ff @(posedge clk) begin
    v1 <= drain && !rst; L1 <= L;  j1 <= j;  dq1 <= dq;
    v2 <= v1 && !rst;    L2 <= L1; j2 <= j1; dq2 <= dq1;
    v3 <= v2 && !rst;    L3 <= L2; j3 <= j2; dq3 <= dq2;
    v4 <= v3 && !rst;    L4 <= L3; j4 <= j3; dq4 <= dq3;
    v5 <= v4 && !rst;    L5 <= L4; j5 <= j4; dq5 <= dq4;
  end

  // ------------------------------------------------------------ conv1 output: fm1e / fm1o (LUT RAM)
  (* ram_style = "distributed" *) logic [63:0] fm1e [128];
  (* ram_style = "distributed" *) logic [63:0] fm1o [128];
  always_ff @(posedge clk)
    if (v5 && L5 == 0) begin
      fm1e[{j5, dq5}] <= q[0];                     // pooled row 2*dq   of channel j
      fm1o[{j5, dq5}] <= q[1];                     // pooled row 2*dq+1
    end
  logic [63:0] fm1_rd;
  assign fm1_rd = lrow[0] ? fm1o[{lc[3:0], lrow[3:1]}] : fm1e[{lc[3:0], lrow[3:1]}];

  // ------------------------------------------------------------ conv2 output: 4 banks (LUT RAM)
  // drain step dq writes pooled rows 2dq (bank row parity 0) and 2dq+1 (parity 1) of sub-arrays
  // in row dq[2]; column half cb = sub-array column. Channel = {dq[2], cb, j[2:0]}, local row/2 = dq[1:0].
  logic [3:0][31:0] fm2_rd;
  for (genvar gi = 0; gi < 2; gi++) begin : g_fm2i
    for (genvar gcb = 0; gcb < 2; gcb++) begin : g_fm2c
      (* ram_style = "distributed" *) logic [31:0] mem [128];
      logic wcb;
`ifdef MUT_FMAP
      assign wcb = !gcb[0];
`else
      assign wcb = gcb[0];
`endif
      always_ff @(posedge clk)
        if (v5 && L5 == 1) mem[{dq5[2], wcb, j5[2:0], dq5[1:0]}] <= q[gi][gcb*8 +: 8];
      assign fm2_rd[gi*2 + gcb] = mem[{lc[4:0], lrow[2:1]}];
    end
  end

  // ------------------------------------------------------------ conv3 output: registers
  logic [3:0] fm3 [64][4][4];
  for (genvar ga = 0; ga < 4; ga++) begin : g_f3a           // channel = ga * 16 + gb
    for (genvar gb = 0; gb < 16; gb++) begin : g_f3b
      for (genvar gy = 0; gy < 4; gy++) begin : g_f3y
        for (genvar gx = 0; gx < 4; gx++) begin : g_f3x
          localparam int CH = ga * 16 + gb, K = CH / 4, JJ = CH % 4;
          localparam int PY = (K / 4) * 4 + gy, PX = (K % 4) * 4 + gx;
          always_ff @(posedge clk)
            if (v5 && L5 == 2 && int'(j5) == JJ && int'(dq5) == PY / 2) fm3[CH][gy][gx] <= q[PY % 2][PX];
        end
      end
    end
  end

  // ------------------------------------------------------------ plane rows for the array
  logic [255:0] img_rd;
  assign img_rd = img[{bank_q, lc[1:0], lrow[4:0]}];
  logic        a_ld_en;
  logic [4:0]  a_ld_row;
  logic [N-1:0][7:0] a_ld_data;
  always_comb begin
    a_ld_en  = (state == S_LOAD0 || state == S_RUN) && int'(lrow) < H && int'(lc) < C;
    a_ld_row = lrow[4:0];
    for (int x = 0; x < N; x++) begin
      a_ld_data[x] = 8'd0;
      if (L == 0) a_ld_data[x] = img_rd[x*8 +: 8];
      else if (L == 1 && x < 16) a_ld_data[x] = {4'd0, fm1_rd[x*4 +: 4]};
      else if (L == 2 && x < 8)  a_ld_data[x] = {4'd0, fm2_rd[{lrow[0], lc[3]}][x*4 +: 4]};
    end
  end

  // ------------------------------------------------------------ weight banks (block RAM)
  logic issue;
  assign issue = (state == S_RUN);
  logic [11:0] wb_addr;
  always_comb begin
    int off;
    off = (L == 0) ? 0 : (L == 1) ? 432 : 1584;
    wb_addr = 12'(off + (int'(j) * C + int'(c)) * 9 + int'(r) * 3 + int'(s));
  end
  logic [15:0][3:0] wb_q;
  for (genvar k = 0; k < 16; k++) begin : g_wb
    rc_rom #(.WIDTH(4), .DEPTH(WB_DEPTH), .FILE({MDIR, WBF[k]})) u_wb (.clk, .addr(wb_addr), .dout(wb_q[k]));
  end
  logic signed [15:0][3:0] w_sub;
  always_comb
    for (int k = 0; k < 16; k++)
`ifdef MUT_BANK
      w_sub[k] = wb_q[0];
`else
      w_sub[k] = wb_q[k];
`endif
  logic mac_d, first_d;
  logic [1:0] r_d, s_d;
  logic [3:0] j_d;
  always_ff @(posedge clk) begin               // controls delayed to line up with the ROM read
    mac_d   <= issue;
    first_d <= issue && c == 0 && r == 0 && s == 0;
    r_d <= r; s_d <= s; j_d <= j;
  end
  logic swap;
  assign swap = issue && j == 0 && r == 0 && s == 0;

  // ------------------------------------------------------------ dir per sub-array (pooling min/max)
  logic d1 [16], d2 [32], d3 [64];
  initial begin
    $readmemh({MDIR, "/conv1_dir.mem"}, d1);
    $readmemh({MDIR, "/conv2_dir.mem"}, d2);
    $readmemh({MDIR, "/conv3_dir.mem"}, d3);
  end
  logic [15:0] dir_sub;
  always_comb
    for (int k = 0; k < 16; k++) begin
      int m;
      m = k * (16 >> L3) + int'(j3);           // drain stage D3
      dir_sub[k] = (L3 == 0) ? (k == 0 && d1[m[3:0]]) : (L3 == 1) ? (k < 4 && d2[m[4:0]]) : d3[m[5:0]];
    end

  // ------------------------------------------------------------ the array
  logic [31:0][31:0][AW-1:0] acc_arr;
  rc_array #(.N(N), .NACC(16), .AW(AW), .PIPE(1'b1), .POOL(1'b0), .MULT(MULT)) u_arr (
    .clk, .mode, .ld_en(a_ld_en), .ld_raw(1'b0), .ld_row(a_ld_row), .ld_data(a_ld_data),
    .swap, .mac_en(mac_d), .first(first_d), .r(r_d), .s(s_d), .idx(j_d),
    .w_sub, .rd_idx(j), .dir_sub, .pool_acc(), .acc_all(acc_arr));

  // ------------------------------------------------------------ drain: 32 requantiser lanes
  function automatic logic [3:0] requant(input logic signed [TW-1:0] a, input logic [300:0] tw);
    logic [4:0] n;
    n = 0;
    for (int k = 0; k < 15; k++) begin
      logic signed [TW-1:0] t;
      t = $signed(tw[k*TW +: TW]);
      n += (tw[300] ? (a <= t) : (a >= t)) ? 5'd1 : 5'd0;
    end
    return n[3:0];
  endfunction
  logic [5:0] thr_addr;
  always_comb
    case (L3)
      2'd0:    thr_addr = 6'(int'(j3));
      2'd1:    thr_addr = 6'(16 + int'(dq3[2]) * 8 + int'(j3));
      default: thr_addr = 6'(32 + int'(dq3[2:1]) * 4 + int'(j3));
    endcase
  logic [5:0]        thr_a1;              // thr_addr registered (stage D4)
  logic [3:0][300:0] thw;
  for (genvar g = 0; g < 4; g++) begin : g_thr
    (* rom_style = "distributed" *) logic [300:0] mem [64];
    initial $readmemh({MDIR, THF[g]}, mem);
`ifdef MUT_LANE
    if (g == 0) begin : g_own
      assign thw[g] = mem[thr_a1];
    end else begin : g_g0
      assign thw[g] = g_thr[0].mem[thr_a1];
    end
`else
    assign thw[g] = mem[thr_a1];
`endif
  end
  // D2 -> D3: each block row (8 PE rows) picks its upper or lower 4 rows
  // D3 -> D4: pick the block row; the dir bits and the threshold address
  // D4 -> D5: 32 pooling windows (max, or min for dir = 1); threshold words
  // D5      : 15 compares per lane, written into the feature maps
  logic [3:0][3:0][31:0][AW-1:0] sel4;    // [block row][row][column]
  logic [3:0][31:0][AW-1:0] row4;
  logic [1:0][15:0]         dsel;
  logic signed [1:0][15:0][AW-1:0] pq;
  logic [3:0][300:0]        thq;
  function automatic logic signed [AW-1:0] pick(input logic signed [AW-1:0] a, b, input logic mn);
    return ((a < b) ^ mn) ? b : a;
  endfunction
  always_ff @(posedge clk) begin
    thr_a1 <= thr_addr;
    thq    <= thw;
    for (int b = 0; b < 4; b++)
      for (int i = 0; i < 4; i++) sel4[b][i] <= acc_arr[{2'(b), dq2[0], 2'(i)}];
    for (int i = 0; i < 4; i++) row4[i] <= sel4[dq3[2:1]][i];
    for (int i = 0; i < 2; i++)
      for (int px = 0; px < 16; px++) begin
        dsel[i][px] <= dir_sub[(L3 == 0) ? 4'd0 : (L3 == 1) ? {2'b00, dq3[2], px[3]} : {dq3[2:1], px[3:2]}];
        pq[i][px]   <= pick(pick(row4[2*i][2*px], row4[2*i][2*px+1], dsel[i][px]),
                            pick(row4[2*i+1][2*px], row4[2*i+1][2*px+1], dsel[i][px]), dsel[i][px]);
      end
  end
  always_comb
    for (int i = 0; i < 2; i++)
      for (int px = 0; px < 16; px++)
        q[i][px] = requant(TW'($signed(pq[i][px])), thq[px / 4]);

  // ------------------------------------------------------------ FC unit (64 lanes)
  localparam int LGK = $clog2(FCK);
  localparam int FIX = FCK - 1;             // files for 1, 2 and 4 inputs per cycle sit at 0, 1..2, 3..6
  localparam string FC1F [7] = '{"/fc1_k1_0.mem", "/fc1_k2_0.mem", "/fc1_k2_1.mem", "/fc1_k4_0.mem",
                                 "/fc1_k4_1.mem", "/fc1_k4_2.mem", "/fc1_k4_3.mem"};
  localparam string FC2F [7] = '{"/fc2_k1_0.mem", "/fc2_k2_0.mem", "/fc2_k2_1.mem", "/fc2_k4_0.mem",
                                 "/fc2_k4_1.mem", "/fc2_k4_2.mem", "/fc2_k4_3.mem"};
  logic [FCK-1:0][255:0] fc1_wq;          // input i of the group: 64 weights
  logic [FCK-1:0][39:0]  fc2_wq;
  for (genvar i = 0; i < FCK; i++) begin : g_fw
    rc_rom #(.WIDTH(256), .DEPTH(1024 / FCK), .FILE({MDIR, FC1F[FIX + i]})) u_fw1 (.clk, .addr(fc[9-LGK:0]), .dout(fc1_wq[i]));
    rc_rom #(.WIDTH(40),  .DEPTH(64 / FCK),   .FILE({MDIR, FC2F[FIX + i]})) u_fw2 (.clk, .addr(fc[5-LGK:0]), .dout(fc2_wq[i]));
  end
  logic [TW-1:0] tf1 [64*15];
  logic          df1 [64];
  logic [31:0]   bias [10];
  initial begin
    $readmemh({MDIR, "/fc1_thr.mem"}, tf1);
    $readmemh({MDIR, "/fc1_dir.mem"}, df1);
    $readmemh({MDIR, "/fc2_bias.mem"}, bias);
  end
  logic [3:0] fa1 [64];
  logic [63:0][TW-1:0] facc;
  logic [FCK-1:0][3:0] fa_q;
  logic fmac_d, ffirst_d, fsel1_d, fmac_p, ffirst_p;
  logic signed [63:0][10:0] fsum;          // sum of FCK products per output, registered before the accumulator
  logic [9:0] fbase;
  assign fbase = 10'(fc << LGK);
  always_ff @(posedge clk) begin
    for (int i = 0; i < FCK; i++)          // FC1 input c = ch*16 + h*4 + w; FCK values share ch and h
      fa_q[i] <= (state == S_FC1) ? fm3[fbase[9:4]][fbase[3:2]][fbase[1:0] | 2'(i)] : fa1[fbase[5:0] | 6'(i)];
    fmac_p <= fmac_d; ffirst_p <= ffirst_d;
    fsel1_d  <= (state == S_FC1);
    fmac_d   <= (state == S_FC1 || state == S_FC2);
    ffirst_d <= (state == S_FC1 || state == S_FC2) && fc == 0;
    for (int m = 0; m < 64; m++) begin
      logic signed [10:0] t;
      logic signed [3:0]  wv;
      logic signed [8:0]  pr;             // full 4 x 5-bit signed product: the width must not depend on how a
                                          // tool sizes the inside of a cast (11'(a * b) may be only 5 bits)
      t = '0;
      for (int i = 0; i < FCK; i++) begin
        wv = fsel1_d ? $signed(fc1_wq[i][m*4 +: 4]) : (m < 10 ? $signed(fc2_wq[i][(m % 10)*4 +: 4]) : 4'sd0);
        pr = wv * $signed({1'b0, fa_q[i]});
        t  = t + pr;
      end
      fsum[m] <= t;
      if (fmac_p) facc[m] <= (ffirst_p ? TW'(0) : facc[m]) + TW'($signed(fsum[m]));
    end
  end
  logic [63:0][3:0] fq;
  always_comb
    for (int m = 0; m < 64; m++) begin
      logic [4:0] n;
      n = 0;
      for (int k = 0; k < 15; k++)
        n += (df1[m] ? ($signed(facc[m]) <= $signed(tf1[m*15 + k])) : ($signed(facc[m]) >= $signed(tf1[m*15 + k])))
             ? 5'd1 : 5'd0;
      fq[m] = n[3:0];
    end
  for (genvar ga = 0; ga < 4; ga++) begin : g_fa1          // 4 x 16 (keeps each generate loop short)
    for (genvar gb = 0; gb < 16; gb++) begin : g_fb
      always_ff @(posedge clk) if (state == S_FC1Q) fa1[ga*16 + gb] <= fq[ga*16 + gb];
    end
  end
  logic signed [9:0][31:0] lg;
  always_comb for (int m = 0; m < 10; m++) lg[m] = 32'($signed(facc[m])) + $signed(bias[m]);
  // argmax over 10 cycles (one compare per cycle); strict '>' keeps the lowest index on ties
  logic signed [9:0][31:0] lgq;
  logic signed [31:0]      best;
  always_ff @(posedge clk)
    if (state == S_FC2Q) lgq <= lg;
    else if (state == S_AMAX) begin
      lgq <= lgq >> 32;
      if (ak == 0 || $signed(lgq[0]) > best) best <= lgq[0];
    end

  // ------------------------------------------------------------ FSM
  always_ff @(posedge clk) begin
    if (rst) begin
      state <= S_IDLE; done <= 1'b0; cyc <= '0; cycles <= '0; pred <= '0; layer_cycles <= '0;
      L <= '0; c <= '0; j <= '0; r <= '0; s <= '0; lrow <= '0; lc <= '0; dq <= '0; fc <= '0; lstart <= '0;
      fl <= '0; ak <= '0;
    end else begin
      if (!loading) cyc <= cyc + 1;
      if (a_ld_en) lrow <= lrow + 1;
      case (state)
        S_IDLE, S_DONE: if (start) begin
          state <= S_LOAD0; done <= 1'b0; cyc <= '0; lstart <= '0;
          L <= '0; c <= '0; j <= '0; r <= '0; s <= '0; lrow <= '0; lc <= '0; dq <= '0; fc <= '0;
        end
        S_LOAD0: if (int'(lrow) == H - 1) begin state <= S_RUN; lc <= 6'd1; lrow <= '0; end
        S_RUN: begin
          if (s != 2) s <= s + 1;
          else begin
            s <= '0;
            if (r != 2) r <= r + 1;
            else begin
              r <= '0;
              if (int'(j) != MPER - 1) j <= j + 1;
              else begin
                j <= '0;
                if (int'(c) == C - 1) state <= S_FLUSH;
                else begin c <= c + 1; lc <= lc + 1; lrow <= '0; end
              end
            end
          end
        end
        S_FLUSH: begin fl <= (fl == 2) ? 2'd0 : fl + 2'd1; if (fl == 2) state <= S_DRAIN; j <= '0; dq <= '0; end
        S_DRAIN: begin
          if (dq != 3'd7) dq <= dq + 1;
          else begin
            dq <= '0;
            if (int'(j) != MPER - 1) j <= j + 1;
            else begin
              j <= '0; c <= '0; lrow <= '0; lc <= '0;
              layer_cycles[L] <= cyc + 1 - lstart; lstart <= cyc + 1;
              if (L == 2) begin state <= S_FC1; fc <= '0; end
              else begin L <= L + 1; state <= S_LOAD0; end
            end
          end
        end
        S_FC1:  if (fc == 11'(1024 / FCK - 1)) state <= S_FC1F; else fc <= fc + 1;
        S_FC1F: begin fl <= (fl == 1) ? 2'd0 : fl + 2'd1; if (fl == 1) state <= S_FC1Q; end
        S_FC1Q: begin
          state <= S_FC2; fc <= '0;
          layer_cycles[3] <= cyc + 1 - lstart; lstart <= cyc + 1;
        end
        S_FC2:  if (fc == 11'(64 / FCK - 1)) state <= S_FC2F; else fc <= fc + 1;
        S_FC2F: begin fl <= (fl == 1) ? 2'd0 : fl + 2'd1; if (fl == 1) state <= S_FC2Q; end
        S_FC2Q: begin state <= S_AMAX; ak <= '0; end
        S_AMAX: begin
          ak <= ak + 1;
          if (ak == 0 || $signed(lgq[0]) > best) pred <= ak;
          if (ak == 4'd9) begin
            state <= S_DONE; done <= 1'b1; cycles <= cyc + 1;
            layer_cycles[4] <= cyc + 1 - lstart;
          end
        end
        default: state <= S_IDLE;
      endcase
    end
  end

  // ------------------------------------------------------------ verification taps
  assign dr_valid  = v5;
  assign dr_layer  = L5;
  assign dr_j      = j5;
  assign dr_py0    = {dq5, 1'b0};
  assign dr_q      = q;
  assign acc_valid = v5 && dq5 == 0;
  logic [31:0][31:0][AW-1:0] acc_t1, acc_t2, acc_t3;  // lines the debug tap up with stage D5 (removed in synthesis)
  always_ff @(posedge clk) begin acc_t1 <= acc_arr; acc_t2 <= acc_t1; acc_t3 <= acc_t2; end
  always_comb
    for (int y = 0; y < 32; y++)
      for (int x = 0; x < 32; x++) acc_all[y][x] = 32'($signed(acc_t3[y][x]));
  assign fc1_valid = (state == S_FC1Q);
  always_comb for (int m = 0; m < 64; m++) fc1_acc[m] = 32'($signed(facc[m]));
  assign fc1_act   = fq;
  assign fc2_valid = (state == S_FC2Q);
  assign logits    = lg;
endmodule
