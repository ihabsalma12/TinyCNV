// Two neighbouring PEs of the reconfigurable array (columns 2p and 2p+1, same row, so always in the
// same sub-array and always using the SAME weight). Two pipeline stages in front of the accumulators:
//   stage 1: pixel and weight registers        stage 2: product register        then acc[idx] += product
// MULT selects the multiplier, with identical results and identical timing in cycles:
//   0 : two 4x8 multipliers in LUTs
//   1 : two DSP48E2 (one MAC per DSP)
//   2 : one DSP48E2 for both products (Track C packing):
//         (a0 + a1 * 2^K) * w = w*a0 + (w*a1) * 2^K
//       The low field holds ONE product, not a sum: |w*a0| <= 8*255 = 2,040 < 2^(K-1), so K = 16 is safe
//       for any chain length (the sums are kept in the LUT-RAM accumulators, because each PE holds up to
//       16 of them and a DSP has only one P register). a1 * 2^16 < 2^24 fits the 27-bit port.
//       Unpacking: a negative low product borrows 1 from the high field; it is added back as carry-in.
// The accumulators are a separate module (rc_acc_pair) with its hierarchy kept: in the first Vivado build the adder
// of PE 1 went into a second DSP, so a pair used 2 DSPs instead of 1.
module rc_pe_pair #(
  parameter int NACC = 16,
  parameter int AW   = 17,
  parameter int MULT = 2
) (
  input  logic                    clk,
  input  logic                    mac_q,          // accumulator write (aligned with the product register)
  input  logic                    first_q,
  input  logic [$clog2(NACC)-1:0] idx_q,
  input  logic signed [3:0]       w,
  input  logic [7:0]              a0, a1,
  input  logic [$clog2(NACC)-1:0] rd_idx,
  output logic signed [AW-1:0]    acc0, acc1
);
  localparam int K = 16;
  logic signed [3:0] wr;
  logic [7:0]        r0, r1;
  always_ff @(posedge clk) begin wr <= w; r0 <= a0; r1 <= a1; end

  logic signed [12:0] p0, p1;
  logic               c1;
  if (MULT == 2) begin : g_pack
    (* use_dsp = "yes" *) logic signed [30:0] m;
    logic signed [26:0] ad;
    assign ad = $signed({3'b000, r1, 8'd0, r0});      // a0 + a1 * 2^16
    always_ff @(posedge clk) m <= ad * wr;
    assign p0 = m[12:0];
    assign p1 = m[K +: 13];                            // floor: one too small when the low product is negative
`ifdef MUT_BORROW
    assign c1 = 1'b0;
`else
    assign c1 = m[K-1];
`endif
  end else if (MULT == 1) begin : g_dsp
    (* use_dsp = "yes" *) logic signed [12:0] m0, m1;
    always_ff @(posedge clk) begin m0 <= wr * $signed({1'b0, r0}); m1 <= wr * $signed({1'b0, r1}); end
    assign p0 = m0; assign p1 = m1; assign c1 = 1'b0;
  end else begin : g_lut
    (* use_dsp = "no" *) logic signed [12:0] m0, m1;
    always_ff @(posedge clk) begin m0 <= wr * $signed({1'b0, r0}); m1 <= wr * $signed({1'b0, r1}); end
    assign p0 = m0; assign p1 = m1; assign c1 = 1'b0;
  end

  rc_acc_pair #(.NACC(NACC), .AW(AW)) u_acc (.clk, .mac_q, .first_q, .idx_q, .p0, .p1, .c1, .rd_idx, .acc0, .acc1);
endmodule

// Accumulators of the two PEs: adders in LUTs, sums in LUT-RAM. Never in a DSP.
(* use_dsp = "no", keep_hierarchy = "yes" *)
module rc_acc_pair #(
  parameter int NACC = 16,
  parameter int AW   = 17
) (
  input  logic                    clk,
  input  logic                    mac_q, first_q,
  input  logic [$clog2(NACC)-1:0] idx_q,
  input  logic signed [12:0]      p0, p1,         // products
  input  logic                    c1,             // carry-in for PE 1: undoes the borrow of the packed product
  input  logic [$clog2(NACC)-1:0] rd_idx,
  output logic signed [AW-1:0]    acc0, acc1
);
  (* ram_style = "distributed" *) logic signed [AW-1:0] m_acc0 [NACC];
  (* ram_style = "distributed" *) logic signed [AW-1:0] m_acc1 [NACC];
  (* use_dsp = "no" *) logic signed [AW-1:0] s0, s1;
  assign s0 = (first_q ? AW'(0) : m_acc0[idx_q]) + AW'(p0);
  assign s1 = (first_q ? AW'(0) : m_acc1[idx_q]) + AW'(p1) + AW'({1'b0, c1});
  always_ff @(posedge clk) if (mac_q) begin m_acc0[idx_q] <= s0; m_acc1[idx_q] <= s1; end
  assign acc0 = m_acc0[rd_idx];
  assign acc1 = m_acc1[rd_idx];
endmodule
