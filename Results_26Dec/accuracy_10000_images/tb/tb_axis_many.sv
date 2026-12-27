// CIFAR-10 test images back to back through rc_axis_top (the module built in Vivado), 128-bit AXI4-Stream, as a DMA would send
// them. Checks the class and image number of every result against the reference model. +VEC +START +COUNT
`timescale 1ns/1ps
module tb_axis_many;
  logic clk = 0, rst = 1; always #2.5 clk = ~clk;
  logic [127:0] s_axis_tdata = '0; logic s_axis_tvalid = 0, s_axis_tready, s_axis_tlast = 0;
  logic [31:0] m_axis_tdata; logic m_axis_tvalid, m_axis_tready = 1, m_axis_tlast;
  logic [31:0] cnt_busy, cnt_starve, cnt_beats; logic frame_err;
  rc_axis_top #(.MDIR(`MDIR), .FCK(4), .MULT(2), .DW(128), .PINGPONG(1)) dut (.*);
  int start_i, count, nout = 0, match = 0, corr = 0, rcorr = 0, lab [10000], rp [10000]; longint t = 0, t0 = 0, t1 = 0;
  always @(posedge clk) t <= t + 1;
  always @(posedge clk) if (!rst && m_axis_tvalid) begin
    if (int'(m_axis_tdata[3:0]) == rp[nout] && int'(m_axis_tdata[31:4]) == nout && m_axis_tlast) match++;
    else if (nout - match < 10) $display("MISMATCH image %0d: design class %0d number %0d, reference %0d", start_i + nout, m_axis_tdata[3:0], m_axis_tdata[31:4], rp[nout]);
    corr += (int'(m_axis_tdata[3:0]) == lab[nout]); rcorr += (rp[nout] == lab[nout]);
    if (nout == 0) t0 = t; t1 = t; nout++;
    if (nout % 100 == 0) begin $display("progress %0d images, %0d match", nout, match); $fflush; end
  end
  always @(posedge clk) if (t > 20000 + 10000 * longint'(count)) begin $display("ERROR stuck after %0d images", nout); $finish; end
  initial begin
    string vec, line; int fin, fex, x; logic [7:0] pix [3072];
    if (!$value$plusargs("VEC=%s", vec) || !$value$plusargs("START=%d", start_i) || !$value$plusargs("COUNT=%d", count)) begin $display("ERROR arguments"); $finish; end
    fin = $fopen({vec, "/inputs.bin"}, "rb"); fex = $fopen({vec, "/expected.txt"}, "r"); void'($fseek(fin, start_i * 3072, 0));
    for (int k = 0; k < start_i; k++) void'($fgets(line, fex));
    for (int k = 0; k < count; k++) begin
      if ($fscanf(fex, "%d %d", lab[k], rp[k]) != 2) begin $display("ERROR expected.txt"); $finish; end
      void'($fgets(line, fex));
    end
    repeat (10) @(posedge clk); rst <= 0; @(posedge clk);
    for (int n = 0; n < count; n++) begin
      if ($fread(pix, fin) != 3072) begin $display("ERROR inputs.bin"); $finish; end
      for (int b = 0; b < 192; b++) begin
        for (int i = 0; i < 16; i++) s_axis_tdata[i*8 +: 8] <= pix[b * 16 + i];
        s_axis_tvalid <= 1; s_axis_tlast <= (b == 191);
        @(posedge clk); while (!s_axis_tready) @(posedge clk);
      end
    end
    s_axis_tvalid <= 0; wait (nout == count); repeat (5) @(posedge clk);
    $display("RESULT start=%0d images=%0d match=%0d frame_err=%0d design_correct=%0d ref_correct=%0d interval=%.1f", start_i, nout, match, frame_err, corr, rcorr, real'(t1 - t0) / (count - 1));
    $finish;
  end
endmodule
