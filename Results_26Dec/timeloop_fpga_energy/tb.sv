`timescale 1ns/1ps
module tb; logic clk=0; logic [5:0] re='1, we='1, o; always #2.5 clk=~clk;
  mb dut(.clk,.re,.we,.o);
  initial begin repeat(30000) @(posedge clk); #1 re=6'b111011; we=6'b011100; repeat(20) @(posedge clk); $stop; repeat(2000) @(posedge clk); $display("MB_DONE o=%b",o); $stop; end
endmodule
