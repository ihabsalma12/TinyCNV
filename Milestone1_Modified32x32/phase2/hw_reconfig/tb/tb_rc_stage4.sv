// Stage 4 testbench for the MODIFIED 32x32 core (FCK = 4, MULT = 2, two image buffers): many images through the whole network (rc_top), compared with the integer
// reference model. Per image it checks the 10 FC2 logits and the prediction, and counts correct
// predictions against the true label.
//   +VEC=<dir>     inputs.bin and expected.txt from scripts/make_vectors.py
//   +START=<i> +COUNT=<n>   run images i .. i+n-1 (to split the work over several processes)
`timescale 1ns/1ps
module tb_rc_stage4 #(parameter int FCK = 4, parameter int MULT = 2);
  logic clk = 0, rst = 1, start = 0, ldw_en = 0;
  always #5 clk = ~clk;
  logic [6:0]  ldw_row;
  logic [255:0] ldw_data;
  logic done, dr_valid, acc_valid, fc1_valid, fc2_valid;
  logic [3:0] pred, dr_j, dr_py0;
  logic [1:0] dr_layer;
  logic [31:0] cycles;
  logic [4:0][31:0] layer_cycles;
  logic [1:0][15:0][3:0] dr_q;
  logic signed [31:0][31:0][31:0] acc_all;
  logic signed [63:0][31:0] fc1_acc;
  logic [63:0][3:0] fc1_act;
  logic signed [9:0][31:0] logits;

  logic ldw_bank = 0, img_bank = 0;     // image buffers alternate, as in the AXI wrapper
  rc_top #(.MDIR(`MDIR), .FCK(FCK), .MULT(MULT)) dut (.*);

  initial begin
    string vec, line;
    int start_i, count, fin, fex, n, n_match, n_logit_bad, n_correct, n_ref_correct, n_labeled, cmin, cmax;
    logic [7:0] pix [3072];
    if (!$value$plusargs("VEC=%s", vec)) vec = "vectors";
    if (!$value$plusargs("START=%d", start_i)) start_i = 0;
    if (!$value$plusargs("COUNT=%d", count)) count = 1000000;
    fin = $fopen({vec, "/inputs.bin"}, "rb");
    fex = $fopen({vec, "/expected.txt"}, "r");
    if (fin == 0 || fex == 0) begin $display("ERROR cannot open %s/inputs.bin or expected.txt", vec); $finish; end
    for (int k = 0; k < start_i; k++) void'($fgets(line, fex));
    void'($fseek(fin, start_i * 3072, 0));
    repeat (3) @(posedge clk);
    rst <= 0;
    n = 0; n_match = 0; n_logit_bad = 0; n_correct = 0; n_ref_correct = 0; n_labeled = 0;
    cmin = 32'h7fffffff; cmax = 0;
    while (n < count) begin
      int got, lab, rpred, bad;
      int lg [10];
      got = $fread(pix, fin);
      if (got != 3072) break;
      if ($fscanf(fex, "%d %d %d %d %d %d %d %d %d %d %d %d\n", lab, rpred, lg[0], lg[1], lg[2], lg[3], lg[4],
                  lg[5], lg[6], lg[7], lg[8], lg[9]) != 12) break;
      for (int row = 0; row < 96; row++) begin
        @(posedge clk);
        ldw_en <= 1; ldw_row <= 7'(row);
        for (int x = 0; x < 32; x++) ldw_data[x*8 +: 8] <= pix[row * 32 + x];
      end
      @(posedge clk) ldw_en <= 0;
      @(posedge clk) start <= 1;
      @(posedge clk) start <= 0;
      @(posedge clk);                          // done of the previous image is cleared by now
      wait (done);
      @(negedge clk);
      bad = 0;
      for (int m = 0; m < 10; m++) if ($signed(logits[m]) != lg[m]) bad++;
      if (bad != 0 || int'(pred) != rpred) begin
        if (n_logit_bad < 10)
          $display("MISMATCH image %0d: rtl pred %0d ref pred %0d, %0d of 10 logits differ", start_i + n, pred, rpred, bad);
      end else n_match++;
      n_logit_bad += (bad != 0);
      if (lab >= 0) begin
        n_labeled++;
        n_correct += (int'(pred) == lab);
        n_ref_correct += (rpred == lab);
      end
      if (cycles < cmin) cmin = cycles;
      if (cycles > cmax) cmax = cycles;
      n++; ldw_bank = n[0]; img_bank = n[0];
      if (n % 250 == 0) $display("progress %0d images, %0d match", n, n_match);
    end
    $display("STAGE4 start=%0d images=%0d match=%0d logit_mismatch=%0d labeled=%0d rtl_correct=%0d ref_correct=%0d cycles_min=%0d cycles_max=%0d",
             start_i, n, n_match, n_logit_bad, n_labeled, n_correct, n_ref_correct, cmin, cmax);
    $finish;
  end
endmodule
