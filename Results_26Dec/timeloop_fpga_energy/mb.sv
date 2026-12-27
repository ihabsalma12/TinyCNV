// memory energy test: 64 copies of each memory kind, all accessed every cycle with random data
(* keep_hierarchy="yes" *) module src #(parameter int W=17, A=12, SEED=1)(input logic clk, output logic [W-1:0] d, output logic [A-1:0] a, b);
  (* keep="true" *) logic [63:0] s = 64'h9E3779B97F4A7C15 * SEED;
  always_ff @(posedge clk) begin s <= {s[59:0], s[63:60] ^ s[62:59] ^ s[60:57] ^ s[59:56]}; end
  always_ff @(posedge clk) begin d <= s[W-1:0] ^ s[W+20:21]; a <= s[A+40:41]; b <= s[A+28:29]; end
endmodule
(* keep_hierarchy="yes" *) module m_bram #(parameter int W=17, D=1024)(input logic clk, re, we, input logic [W-1:0] d, input logic [$clog2(D)-1:0] ra, wa, output logic [W-1:0] q);
  (* ram_style="block" *) logic [W-1:0] m [D];
  always_ff @(posedge clk) if (we) m[wa] <= d;
  always_ff @(posedge clk) if (re) q <= m[ra];
endmodule
(* keep_hierarchy="yes" *) module m_lut #(parameter int W=17)(input logic clk, we, input logic [W-1:0] d, input logic [3:0] ra, wa, output logic [W-1:0] q);
  (* ram_style="distributed" *) logic [W-1:0] m [16];
  always_ff @(posedge clk) if (we) m[wa] <= d;
  assign q = m[ra];
endmodule
(* keep_hierarchy="yes" *) module grp #(parameter int KIND=0, W=17, D=1024)(input logic clk, re, we, output logic o);
  logic [63:0] x;
  for (genvar i=0;i<64;i++) begin : g
    logic [W-1:0] d,q,qr; logic [11:0] a,b;
    src #(.W(W),.SEED(2*i+1+200*KIND)) u_s(.clk,.d,.a,.b);
    if (KIND==0) m_bram #(.W(W),.D(D)) u_m(.clk,.re,.we,.d,.ra(a[$clog2(D)-1:0]),.wa(b[$clog2(D)-1:0]),.q);
    else         m_lut  #(.W(W)) u_m(.clk,.we,.d,.ra(a[3:0]),.wa(b[3:0]),.q);
    always_ff @(posedge clk) begin qr <= q; x[i] <= ^qr; end
  end
  always_ff @(posedge clk) o <= ^x;
endmodule
module mb(input logic clk, input logic [5:0] re, we, output logic [5:0] o);
  logic [5:0] r, w; always_ff @(posedge clk) begin r<=re; w<=we; end
  grp #(.W(4), .D(4096)) rd4  (.clk,.re(r[0]),.we(w[0]),.o(o[0]));
  grp #(.W(17),.D(1024)) rd17 (.clk,.re(r[1]),.we(w[1]),.o(o[1]));
  grp #(.W(17),.D(1024)) wr17 (.clk,.re(r[2]),.we(w[2]),.o(o[2]));
  grp #(.W(17),.D(1024)) rw17 (.clk,.re(r[3]),.we(w[3]),.o(o[3]));
  grp #(.KIND(1),.W(17)) lut17(.clk,.re(r[4]),.we(w[4]),.o(o[4]));
  grp #(.KIND(1),.W(4))  lut4 (.clk,.re(r[5]),.we(w[5]),.o(o[5]));
endmodule
