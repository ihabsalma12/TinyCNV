// Unit test for pe_pair (Track C): the packed DSP pair must equal two independent
// accumulators bit for bit, for every chain the TinyCNV layers can produce.
//   * DUT  : K = 21 (the design value), ZERO_GATE = 0 and 1
//   * NEG  : K = 17, below the FC1 requirement (18 bits): it MUST fail on the FC1 worst case,
//            which shows the guard-bit check is not decorative.
// Prints one CHECK line per test group and a final UNIT SUMMARY.
`timescale 1ns/1ps
module tb_pe_pair;
  localparam int K_OK  = 21;
  localparam int K_BAD = 17;

  logic clk = 0;
  always #5 clk = ~clk;

  logic              en, first;
  logic signed [3:0] wl, wh;
  logic        [7:0] a;
  logic signed [31:0] lo0, hi0, lo1, hi1, lob, hib;

  pe_pair #(.K(K_OK),  .ZERO_GATE(1'b0)) dut0 (.clk, .en, .first, .w_lo(wl), .w_hi(wh), .a, .acc_lo(lo0), .acc_hi(hi0));
  pe_pair #(.K(K_OK),  .ZERO_GATE(1'b1)) dut1 (.clk, .en, .first, .w_lo(wl), .w_hi(wh), .a, .acc_lo(lo1), .acc_hi(hi1));
  pe_pair #(.K(K_BAD), .ZERO_GATE(1'b0)) neg  (.clk, .en, .first, .w_lo(wl), .w_hi(wh), .a, .acc_lo(lob), .acc_hi(hib));

  longint ref_lo, ref_hi;
  int     errors = 0, chains = 0, macs = 0, neg_bad = 0;

  // one MAC per clock; drive on the falling edge so the rising edge samples stable values
  task automatic mac(input int w_lo, input int w_hi, input int av, input bit is_first);
    @(negedge clk);
    en = 1; first = is_first; wl = 4'(w_lo); wh = 4'(w_hi); a = 8'(av);
    if (is_first) begin ref_lo = 0; ref_hi = 0; end
    ref_lo += w_lo * av; ref_hi += w_hi * av;
    macs++;
  endtask

  task automatic check(input string tag);
    @(negedge clk); en = 0;
    @(negedge clk);
    chains++;
    if (lo0 != ref_lo || hi0 != ref_hi || lo1 != ref_lo || hi1 != ref_hi) begin
      errors++;
      if (errors <= 5)
        $display("  MISMATCH %s: ref lo %0d hi %0d | ZG0 lo %0d hi %0d | ZG1 lo %0d hi %0d",
                 tag, ref_lo, ref_hi, lo0, hi0, lo1, hi1);
    end
    if (lob != ref_lo || hib != ref_hi) neg_bad++;
  endtask

  // a full chain of n MACs with constant operands
  task automatic chain_const(input int n, input int w_lo, input int w_hi, input int av, input string tag);
    for (int t = 0; t < n; t++) mac(w_lo, w_hi, av, t == 0);
    check(tag);
  endtask

  function automatic int rnd(input int lo, input int hi);
    return lo + int'($urandom % (hi - lo + 1));
  endfunction

  int e0, nb0, n_rand;
  initial begin
    en = 0; first = 0; wl = 0; wh = 0; a = 0;
    void'($urandom(32'd627));
    repeat (2) @(negedge clk);

    // 1) worst cases of every TinyCNV layer: chain = fan-in, |w| = 7, a = layer maximum
    e0 = errors;
    chain_const(27,   -7,  7, 255, "conv1 lo-, hi+");
    chain_const(27,    7, -7, 255, "conv1 lo+, hi-");
    chain_const(144,  -7, -7, 15,  "conv2 both -");
    chain_const(288,   7,  7, 15,  "conv3 both +");
    chain_const(1024, -7,  7, 15,  "fc1 lo-, hi+");
    chain_const(1024,  7, -7, 15,  "fc1 lo+, hi-");
    chain_const(64,   -7, -7, 15,  "fc2 both -");
    $display("CHECK layer worst cases      : %0d mismatches", errors - e0);

    // 2) borrow edges: low field exactly -1, 0, +1 and sign flips inside a chain
    e0 = errors;
    chain_const(1, -1,  3, 1, "L = -1");
    chain_const(1,  0, -5, 9, "L = 0");
    chain_const(1,  1, -1, 1, "L = +1");
    for (int t = 0; t < 200; t++) mac((t % 2) ? 7 : -7, (t % 3) ? -7 : 7, 255, t == 0);
    check("alternating signs, a = 255");
    mac(-7, 7, 255, 1); mac(7, -7, 255, 0); mac(-1, 0, 1, 0);   // ends at L = -1 after large swings
    check("returns to L = -1");
    $display("CHECK borrow / sign edges    : %0d mismatches", errors - e0);

    // 3) zero activations: gated build must still match (first MAC with a = 0 included)
    e0 = errors;
    for (int t = 0; t < 50; t++) mac(rnd(-7, 7), rnd(-7, 7), (t % 4 == 0) ? 0 : rnd(1, 15), t == 0);
    check("mixed zeros");
    for (int t = 0; t < 10; t++) mac(rnd(-7, 7), rnd(-7, 7), 0, t == 0);
    check("all zeros");
    $display("CHECK zero activations       : %0d mismatches", errors - e0);

    // 4) random chains in the legal region: conv1-like (a <= 255, n <= 27) and
    //    hidden-layer-like (a <= 15, n <= 1024), weights over the full 4-bit range -8..7
    e0 = errors; n_rand = 0;
    for (int c = 0; c < 400; c++) begin
      bit big = (c % 2 == 0);
      int n = big ? rnd(1, 27) : rnd(1, 1024);
      for (int t = 0; t < n; t++) mac(rnd(-8, 7), rnd(-8, 7), big ? rnd(0, 255) : rnd(0, 15), t == 0);
      check($sformatf("random chain %0d (n=%0d)", c, n));
      n_rand++;
    end
    $display("CHECK random chains (%0d)   : %0d mismatches", n_rand, errors - e0);

    // 5) negative test: K = 17 must break on the FC1 worst case (|L| = 107,520 >= 2^16)
    nb0 = neg_bad;
    chain_const(1024, -7, 7, 15, "fc1 worst, K=17");
    $display("CHECK K=%0d on FC1 worst case : %s", K_BAD, (neg_bad > nb0) ? "fails as expected" : "DID NOT FAIL (test is wrong)");
    if (neg_bad == nb0) errors++;

    $display("UNIT SUMMARY: %0d chains, %0d MACs, %0d errors (K=%0d, ZERO_GATE 0 and 1)",
             chains, macs, errors, K_OK);
    $finish;
  end
endmodule
