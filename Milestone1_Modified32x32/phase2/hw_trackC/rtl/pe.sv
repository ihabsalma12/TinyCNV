// Processing element: one signed 4-bit weight x one unsigned 8-bit activation per cycle,
// accumulated into a 32-bit register (output stationary: the psum never leaves the PE
// until the tile is drained).
//   en    : a valid operand pair is present this cycle
//   first : first MAC of a new output tile -> overwrite instead of accumulate
//   ZERO_GATE (Track A hook, default off): when a == 0 the adder and register are not
//   enabled. The result is unchanged (adding 0), only the switching activity is saved.
// Track C folder: use_dsp forces one DSP48E2 per MAC, so the packed array (pe_pair.sv) is
// compared against a 64-DSP baseline and not against LUT multipliers.
(* use_dsp = "yes" *)
module pe #(
  parameter bit ZERO_GATE = 1'b0
) (
  input  logic               clk,
  input  logic               en,
  input  logic               first,
  input  logic signed [3:0]  w,
  input  logic        [7:0]  a,
  output logic signed [31:0] acc
);
  logic signed [12:0] prod;
  logic               live;

  assign prod = w * $signed({1'b0, a});          // 4b signed x 9b signed -> 13b signed
  assign live = !ZERO_GATE || (a != 8'd0);

  always_ff @(posedge clk) begin
    if (en) begin
      if (first)     acc <= live ? 32'(prod) : 32'sd0;
      else if (live) acc <= acc + 32'(prod);
    end
  end
endmodule
