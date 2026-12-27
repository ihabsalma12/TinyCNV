// Reconfigurable N x N PE array (N = 32): one PE per output pixel, split into sub-arrays of
// H x H = (N >> mode) x (N >> mode) pixels, each holding one whole output feature map:
//   mode 0: 1 x 32x32 (Conv1)   mode 1: 4 x 16x16 (Conv2)   mode 2: 16 x 8x8 (Conv3)
// Sub-array id of PE (gy, gx): sid = (gy / H) * (N / H) + gx / H.
//
// Input planes (8-bit), double-buffered: ld_* writes the next plane, swap makes it current.
//   ld_raw = 0: shared plane. ld_data holds one H-pixel row of the layer's input channel and is
//               written to local row ld_row of EVERY sub-array (all sub-arrays read the same input
//               channel; they differ only in the output channels they compute). H cycles per plane.
//   ld_raw = 1: test load. ld_data holds a full N-pixel global row ld_row, so neighbouring
//               sub-arrays can hold different data (used to prove nothing leaks across a boundary).
// 3x3 window: for filter tap (r, s), PE (gy, gx) reads the current plane at (gy+r-1, gx+s-1)
//   through a 9-way neighbour select. Positions outside the PE's own sub-array give 0: that is
//   the zero padding of the layer and the cut between sub-arrays in one rule. Nothing is shifted,
//   so no pixel can be lost between taps.
// Weights: one 4-bit weight per sub-array per cycle (w_sub[sid]); all PEs of a sub-array share it.
// Pooling: for accumulator rd_idx, each 2x2 window at (2py, 2px) gives max of its four sums,
//   or min for sub-arrays computing a channel with dir = 1 (dir_sub[sid]); requantising after
//   this is exact (stage 0).
// Mutations for the testbench: MUT_NOCUT (only the global edge pads, sub-arrays leak),
//   MUT_NOPAD (out-of-range reads wrap around instead of giving 0), MUT_DIRSWAP (min/max swapped);
//   rc_pe.sv has MUT_ONEACC (every channel accumulates into accumulator 0).
module rc_array #(
  parameter int N    = 32,
  parameter int NACC = 16,
  parameter int AW   = 32,
  parameter bit PIPE = 1'b0,     // 1: registered distribution (2 stages) + PE pairs with operand and product registers
  parameter int MULT = 0,        // with PIPE: 0 = LUT multipliers, 1 = one DSP per PE, 2 = one DSP per two PEs
  parameter bit POOL = 1'b1      // 0: leave out the per-window pooling (rc_top pools after its row mux)
) (
  input  logic                          clk,
  input  logic [1:0]                    mode,
  input  logic                          ld_en,
  input  logic                          ld_raw,
  input  logic [$clog2(N)-1:0]          ld_row,
  input  logic [N-1:0][7:0]             ld_data,
  input  logic                          swap,
  input  logic                          mac_en,
  input  logic                          first,
  input  logic [1:0]                    r, s,
  input  logic [$clog2(NACC)-1:0]       idx,
  input  logic signed [15:0][3:0]       w_sub,
  input  logic [$clog2(NACC)-1:0]       rd_idx,
  input  logic [15:0]                   dir_sub,
  output logic signed [N/2-1:0][N/2-1:0][AW-1:0] pool_acc,
  output logic signed [N-1:0][N-1:0][AW-1:0]     acc_all     // accumulator rd_idx of every PE
);
  localparam int LGN = $clog2(N);
  localparam int IW  = $clog2(NACC);
  localparam int BL  = N / 4;                 // smallest sub-array side: the array is 4 x 4 blocks of BL x BL PEs

  // ---------------------------------------------------------------- distribution to the PEs
  // One signal cannot cross the chip to 1,024 PEs and still do useful work in the same 5 ns cycle (post-route
  // report of the first version: 3.8 ns of wire from a weight RAM to its PEs). With PIPE = 1 everything that
  // enters the array takes two register stages: stage 1 next to the source (for the weights it can be the block
  // RAM's own output register), stage 2 = local copies: per block (weight, plane data) or per strip of BL PEs in
  // one row (controls). `keep` stops synthesis from merging the identical copies again.
  // All inputs are delayed by the same two cycles, so the schedule in rc_top does not change.
  logic [1:0]              mode_1, r_1, s_1;
  logic                    ld_en_1, ld_raw_1, swap_1;
  logic [LGN-1:0]          ld_row_1;
  logic [N-1:0][7:0]       ld_data_1;
  logic signed [15:0][3:0] w_1;
  logic                    mac_1, mac_2, mac_o, first_1, first_2, first_o;
  logic [IW-1:0]           idx_1, idx_2, idx_o, rd_1;
  if (PIPE) begin : g_st1
    always_ff @(posedge clk) begin
      mode_1 <= mode; r_1 <= r; s_1 <= s; swap_1 <= swap; w_1 <= w_sub; rd_1 <= rd_idx;
      ld_en_1 <= ld_en; ld_raw_1 <= ld_raw; ld_row_1 <= ld_row; ld_data_1 <= ld_data;
      mac_1 <= mac_en; first_1 <= first;   idx_1 <= idx;
      mac_2 <= mac_1;  first_2 <= first_1; idx_2 <= idx_1;       // lines up with the local copies
      mac_o <= mac_2;  first_o <= first_2; idx_o <= idx_2;       // operand stage
    end
  end else begin : g_wire1
    always_comb begin
      mode_1 = mode; r_1 = r; s_1 = s; swap_1 = swap; w_1 = w_sub; rd_1 = rd_idx;
      ld_en_1 = ld_en; ld_raw_1 = ld_raw; ld_row_1 = ld_row; ld_data_1 = ld_data;
      mac_1 = mac_en; mac_2 = mac_en; mac_o = mac_en; first_1 = first; first_2 = first; first_o = first;
      idx_1 = idx; idx_2 = idx; idx_o = idx;
    end
  end
  logic [LGN-1:0] hmask_1;                    // H - 1 (H is a power of two)
  logic [2:0]     lgh_1;                      // log2(H)
  always_comb begin
    hmask_1 = LGN'((N >> mode_1) - 1); lgh_1 = 3'(LGN - int'(mode_1));
  end
  // per block
  (* keep = "true" *) logic signed [3:0]  w_b  [4][4];
  (* keep = "true" *) logic [BL-1:0][7:0] ld_b [4][4];
  for (genvar by = 0; by < 4; by++) begin : g_by
    for (genvar bx = 0; bx < 4; bx++) begin : g_bx
      logic signed [3:0]  w_n;
      logic [BL-1:0][7:0] ld_n;
      always_comb begin
        w_n = w_1[(((by * BL) >> lgh_1) << (3'(LGN) - lgh_1)) + ((bx * BL) >> lgh_1)];
        for (int k = 0; k < BL; k++) ld_n[k] = ld_raw_1 ? ld_data_1[bx * BL + k] : ld_data_1[LGN'(bx * BL + k) & hmask_1];
      end
      if (PIPE) begin : g_r
        always_ff @(posedge clk) begin w_b[by][bx] <= w_n; ld_b[by][bx] <= ld_n; end
      end else begin : g_c
        always_comb begin w_b[by][bx] = w_n; ld_b[by][bx] = ld_n; end
      end
    end
  end
  // per strip: row gy, columns bx * BL .. bx * BL + BL - 1
  (* keep = "true" *) logic [1:0]    mode_s [N][4], r_s [N][4], s_s [N][4];
  (* keep = "true" *) logic          lden_s [N][4], swap_s [N][4], mac_s [N][4], first_s [N][4];
  (* keep = "true" *) logic [IW-1:0] idx_s [N][4], rd_s [N][4];
  for (genvar gy = 0; gy < N; gy++) begin : g_sy
    logic lden_n;
    assign lden_n = ld_en_1 && (ld_raw_1 ? (gy == int'(ld_row_1)) : ((LGN'(gy) & hmask_1) == ld_row_1));
    for (genvar bx = 0; bx < 4; bx++) begin : g_sx
      if (PIPE) begin : g_r
        always_ff @(posedge clk) begin
          mode_s[gy][bx] <= mode_1; r_s[gy][bx] <= r_1; s_s[gy][bx] <= s_1; rd_s[gy][bx] <= rd_1;
          lden_s[gy][bx] <= lden_n; swap_s[gy][bx] <= swap_1;
          mac_s[gy][bx] <= mac_o; first_s[gy][bx] <= first_o; idx_s[gy][bx] <= idx_o;     // product stage
        end
      end else begin : g_c
        always_comb begin
          mode_s[gy][bx] = mode_1; r_s[gy][bx] = r_1; s_s[gy][bx] = s_1; rd_s[gy][bx] = rd_1;
          lden_s[gy][bx] = lden_n; swap_s[gy][bx] = swap_1;
          mac_s[gy][bx] = mac_o; first_s[gy][bx] = first_o; idx_s[gy][bx] = idx_o;
        end
      end
    end
  end

  logic [7:0] a_cur [N][N];        // current plane, one pixel per PE (registers live in g_y/g_x)

  logic [7:0] a_in [N][N];          // the pixel each PE multiplies this cycle

  logic signed [AW-1:0] accq [N][N];
  for (genvar gy = 0; gy < N; gy++) begin : g_y
    for (genvar gx = 0; gx < N; gx++) begin : g_x
      // this PE's two plane registers (double buffer)
      logic [7:0] nxt, cur;
      always_ff @(posedge clk) begin
        if (lden_s[gy][gx / BL]) nxt <= ld_b[gy / BL][gx / BL][gx % BL];
        if (swap_s[gy][gx / BL]) cur <= nxt;
      end
      assign a_cur[gy][gx] = cur;
      // the 9 neighbours of this PE are fixed wires; positions off the array edge are 0
      logic [7:0] nb [3][3];
      for (genvar dr = 0; dr < 3; dr++) begin : g_dr
        for (genvar ds = 0; ds < 3; ds++) begin : g_ds
`ifdef MUT_NOPAD
          assign nb[dr][ds] = a_cur[(gy + dr - 1 + N) % N][(gx + ds - 1 + N) % N];
`else
          if (gy + dr - 1 >= 0 && gy + dr - 1 < N && gx + ds - 1 >= 0 && gx + ds - 1 < N) begin : g_in
            assign nb[dr][ds] = a_cur[gy + dr - 1][gx + ds - 1];
          end else begin : g_out
            assign nb[dr][ds] = 8'd0;
          end
`endif
        end
      end
      // tap (r, s) is valid only inside this PE's own sub-array (zero padding + sub-array cut)
      logic [LGN:0] ly, lx, h;
      logic [1:0]   rr, ss;
      logic         ok;
      assign rr = r_s[gy][gx / BL];
      assign ss = s_s[gy][gx / BL];
      always_comb begin
        h  = (LGN + 1)'(N >> mode_s[gy][gx / BL]);
        ly = ((LGN + 1)'(gy) & (h - 1'b1)) + (LGN + 1)'(rr);   // local row + r   (valid 1..H)
        lx = ((LGN + 1)'(gx) & (h - 1'b1)) + (LGN + 1)'(ss);   // local column + s (valid 1..H)
`ifdef MUT_NOCUT
        ok = 1'b1;                                           // only the array edge pads
`elsif MUT_NOPAD
        ok = 1'b1;                                           // never pads: reads wrap around
`else
        ok = (ly >= 1) && (ly <= h) && (lx >= 1) && (lx <= h);
`endif
        a_in[gy][gx] = ok ? nb[rr][ss] : 8'd0;
      end
      logic signed [3:0] w;
      assign w = w_b[gy / BL][gx / BL];
      if (PIPE) begin : g_pipe
        if (gx % 2 == 0) begin : g_pair                     // this PE and its right-hand neighbour
          rc_pe_pair #(.NACC(NACC), .AW(AW), .MULT(MULT)) u_pp (
            .clk, .mac_q(mac_s[gy][gx/BL]), .first_q(first_s[gy][gx/BL]), .idx_q(idx_s[gy][gx/BL]), .w,
            .a0(a_in[gy][gx]), .a1(a_in[gy][gx+1]), .rd_idx(rd_s[gy][gx/BL]), .acc0(accq[gy][gx]), .acc1(accq[gy][gx+1]));
        end
      end else begin : g_nopipe
        rc_pe #(.NACC(NACC), .AW(AW)) u_pe (
          .clk, .mac_en, .first, .idx, .w, .a(a_in[gy][gx]), .rd_idx, .acc_q(accq[gy][gx]));
      end
      assign acc_all[gy][gx] = accq[gy][gx];
    end
  end

  // in-array 2x2 pooling of accumulator rd_idx (max, or min for dir = 1): one block per window
  if (!POOL) begin : g_nopool
    assign pool_acc = '0;
  end else begin : g_pool
  for (genvar py = 0; py < N / 2; py++) begin : g_py
    for (genvar px = 0; px < N / 2; px++) begin : g_px
      logic signed [AW-1:0] v0, v1, v2, v3, mx, mn;
      logic d;
      always_comb begin
        v0 = accq[2*py][2*px];   v1 = accq[2*py][2*px+1];
        v2 = accq[2*py+1][2*px]; v3 = accq[2*py+1][2*px+1];
        mx = v0; if (v1 > mx) mx = v1; if (v2 > mx) mx = v2; if (v3 > mx) mx = v3;
        mn = v0; if (v1 < mn) mn = v1; if (v2 < mn) mn = v2; if (v3 < mn) mn = v3;
        d = dir_sub[(((2*py) >> lgh_1) << (3'(LGN) - lgh_1)) + ((2*px) >> lgh_1)];
`ifdef MUT_DIRSWAP
        d = !d;
`endif
        pool_acc[py][px] = d ? mn : mx;
      end
    end
  end
  end
endmodule
