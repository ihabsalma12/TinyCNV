// Reconfigurable-array PE: one output pixel, NACC accumulators (one per output channel this
// sub-array computes, held at once so a loaded input plane is reused across channels).
//   mac_en : acc[idx] <= (first ? 0 : acc[idx]) + w * a      (4-bit signed x 8-bit unsigned)
//   rd_idx : which accumulator acc_q shows (drain / pooling / debug)
module rc_pe #(
  parameter int NACC = 16,
  parameter int AW   = 32
) (
  input  logic                    clk,
  input  logic                    mac_en,
  input  logic                    first,
  input  logic [$clog2(NACC)-1:0] idx,
  input  logic signed [3:0]       w,
  input  logic [7:0]              a,
  input  logic [$clog2(NACC)-1:0] rd_idx,
  output logic signed [AW-1:0]    acc_q
);
  // LUT memory (distributed RAM): one write port (idx) and two asynchronous read ports (idx for the
  // add, rd_idx for the drain), so 16 accumulators cost a few LUTs instead of NACC * AW flip-flops.
  (* ram_style = "distributed" *) logic signed [AW-1:0] acc [NACC];
  logic signed [12:0]   prod;
  assign prod = w * $signed({1'b0, a});
`ifdef MUT_ONEACC
  // mutation for the testbench: every channel accumulates into acc[0]
  always_ff @(posedge clk)
    if (mac_en) acc[0] <= (first ? AW'(0) : acc[0]) + AW'(prod);
`else
  always_ff @(posedge clk)
    if (mac_en) acc[idx] <= (first ? AW'(0) : acc[idx]) + AW'(prod);
`endif
  assign acc_q = acc[rd_idx];
endmodule
