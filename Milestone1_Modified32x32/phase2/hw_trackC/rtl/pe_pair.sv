// Track C: two MACs in one DSP48E2 ("2-in-1 MACC packing").
//
// In the output-stationary array the activation a[j] is shared down column j, and rows i and
// i+1 hold two different output channels. Both products share the operand a, so they can be
// formed by ONE 27x18 multiply:
//
//     (w_lo + w_hi * 2^K) * a  =  w_lo*a  +  (w_hi*a) * 2^K
//
// and accumulated in ONE 48-bit P register:  P = L + H * 2^K,  L = sum w_lo*a,  H = sum w_hi*a.
//
// DSP48E2 mapping (what Vivado should infer; check the utilisation report):
//   A port (27 b) : w_hi << K          D port (27 b) : w_lo (sign-extended)
//   pre-adder     : AD = A + D  -> the packing costs no LUTs
//   B port (18 b) : {0, a}  (a is unsigned 8-bit, so B is never negative)
//   multiplier    : AD * B (27 x 18 -> 45 b),  ALU: P = M (first) or P + M
//
// Guard bits / chain-length overflow (the condition that makes unpacking exact):
//   L must stay inside a signed K-bit field for the WHOLE accumulation chain:
//       |L| <= chain_length * max|w| * max(a)  <  2^(K-1)
//   and H must fit in the 48-K upper bits, and w_hi * 2^K must fit the 27-bit A port.
//   scripts/guard_bits.py checks this for every TinyCNV layer; K = 21 leaves >= 9x headroom.
//
// Unpacking (the classic pitfall is the borrow):
//   lo = sign-extend(P[K-1:0])                         = L exactly
//   hi = (P >>> K) + (lo < 0)                          = H exactly
//   because an arithmetic shift floors: floor(P / 2^K) = H - 1 whenever L < 0.
//
// ZERO_GATE (Track A) still works: both MACs share a, so a == 0 gates the whole DSP.
module pe_pair #(
  parameter int K         = 21,
  parameter bit ZERO_GATE = 1'b0
) (
  input  logic               clk,
  input  logic               en,
  input  logic               first,
  input  logic signed [3:0]  w_lo,     // row 2p   (output channel m)
  input  logic signed [3:0]  w_hi,     // row 2p+1 (output channel m+1)
  input  logic        [7:0]  a,        // shared activation of this column
  output logic signed [31:0] acc_lo,
  output logic signed [31:0] acc_hi
);
  // compile-time limits of the DSP48E2 ports for this K (simulation check; Vivado defines SYNTHESIS)
`ifndef SYNTHESIS
  if (K < 2 || K + 4 > 27 || 48 - K < 20) begin : g_bad_k
    $error("pe_pair: K=%0d does not fit the DSP48E2 ports (need w_hi<<K in 27 b, H in 48-K b)", K);
  end
`endif

  logic signed [26:0] ad;       // pre-adder output (A + D)
  logic signed [17:0] b;
  logic signed [44:0] m;        // 27 x 18 product
  (* use_dsp = "yes" *) logic signed [47:0] p;
  logic               live;

  assign ad   = (27'(w_hi) <<< K) + 27'(w_lo);
  assign b    = 18'({1'b0, a});
  assign m    = ad * b;
  assign live = !ZERO_GATE || (a != 8'd0);

  always_ff @(posedge clk) begin
    if (en) begin
      if (first)     p <= live ? 48'(m) : 48'sd0;
      else if (live) p <= p + 48'(m);
    end
  end

  // unpack
  logic signed [K-1:0]    lo_field;
  logic signed [47-K:0]   hi_floor;
  assign lo_field = p[K-1:0];
  assign hi_floor = p[47:K];                       // = floor(P / 2^K)
  assign acc_lo   = 32'(lo_field);                 // sign-extended
  assign acc_hi   = 32'(hi_floor) + 32'(lo_field[K-1]);   // add back the borrow
endmodule
