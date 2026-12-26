// Folded BatchNorm + QuantReLU: 4-bit activation = number of thresholds passed.
// thr = {dir, T15, ..., T1}; T_k = thr[32*(k-1) +: 32].
//   dir = 0 : count acc >= T_k        dir = 1 : count acc <= T_k
// Matches int_ref.py IntRef.requant() exactly.
module requant (
  input  logic signed [31:0] acc,
  input  logic        [480:0] thr,
  output logic        [3:0]  q
);
  always_comb begin
    q = 4'd0;
    for (int k = 0; k < 15; k++) begin
      if (thr[480] ? (acc <= $signed(thr[32*k +: 32])) : (acc >= $signed(thr[32*k +: 32])))
        q = q + 4'd1;
    end
  end
endmodule
