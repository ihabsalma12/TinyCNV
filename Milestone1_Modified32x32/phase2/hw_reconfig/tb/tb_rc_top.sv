// Stage 3 testbench: the whole network on the reconfigurable 32x32 array, bit-exact against the
// golden vectors (+GOLDEN=<export>/golden, every img* directory).
// Per image: every accumulator and pooled output of conv1..3 (16,384 + 4,096, 8,192 + 2,048,
// 4,096 + 1,024), FC1 accumulators and activations (64 + 64), FC2 logits (10) and the prediction:
// 35,978 values + prediction. Prints total and per-layer cycles.
`timescale 1ns/1ps
module tb_rc_top #(parameter int FCK = 4, parameter int MULT = 2);
  logic clk = 0, rst = 1, start = 0;
  always #5 clk = ~clk;
  logic ldw_en = 0;
  logic [6:0] ldw_row = 0;
  logic [255:0] ldw_data = 0;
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

  logic ldw_bank = 0, img_bank = 0;
  rc_top #(.MDIR(`MDIR), .FCK(FCK), .MULT(MULT)) dut (.*);

  localparam int EXPECT = 16384 + 4096 + 8192 + 2048 + 4096 + 1024 + 64 + 64 + 10;
  logic [31:0] g_in [3072];
  logic [31:0] ga0 [16384], gp0 [4096], ga1 [8192], gp1 [2048], ga2 [4096], gp2 [1024];
  logic [31:0] gf1a [64], gf1q [64], glog [10];
  int gpred, glabel;
  int n_chk, n_bad, shown, n_img, n_pass;
  int HL [3] = '{32, 16, 8};
  int ML [3] = '{16, 32, 64};

  function automatic logic [31:0] gacc(int l, int i);
    return (l == 0) ? ga0[i] : (l == 1) ? ga1[i] : ga2[i];
  endfunction
  function automatic logic [31:0] gpool(int l, int i);
    return (l == 0) ? gp0[i] : (l == 1) ? gp1[i] : gp2[i];
  endfunction
  task automatic check(input string what, input longint got, input longint exp);
    n_chk++;
    if (got != exp) begin
      n_bad++;
      if (shown < 6) begin $display("  MISMATCH %s got %0d expected %0d", what, got, exp); shown++; end
    end
  endtask

  always @(negedge clk) begin
    if (acc_valid) begin
      int l, h, nh, mper;
      l = int'(dr_layer); h = HL[l]; nh = 32 / h; mper = 16 >> l;
      for (int y = 0; y < 32; y++)
        for (int x = 0; x < 32; x++) begin
          int k, m, ly, lx;
          k = (y / h) * nh + x / h; m = k * mper + int'(dr_j); ly = y % h; lx = x % h;
          check($sformatf("L%0d acc m%0d y%0d x%0d", l, m, ly, lx), $signed(acc_all[y][x]),
                $signed(gacc(l, (m * h + ly) * h + lx)));
        end
    end
    if (dr_valid) begin
      int l, h, nh, mper, oh;
      l = int'(dr_layer); h = HL[l]; nh = 32 / h; mper = 16 >> l; oh = h / 2;
      for (int i = 0; i < 2; i++)
        for (int px = 0; px < 16; px++) begin
          int py, k, m, ly, lx;
          py = int'(dr_py0) + i; k = ((2 * py) / h) * nh + (2 * px) / h; m = k * mper + int'(dr_j);
          ly = py % oh; lx = px % oh;
          check($sformatf("L%0d pool m%0d y%0d x%0d", l, m, ly, lx), dr_q[i][px], gpool(l, (m * oh + ly) * oh + lx));
        end
    end
    if (fc1_valid)
      for (int m = 0; m < 64; m++) begin
        check($sformatf("fc1 acc m%0d", m), $signed(fc1_acc[m]), $signed(gf1a[m]));
        check($sformatf("fc1 act m%0d", m), fc1_act[m], gf1q[m]);
      end
    if (fc2_valid)
      for (int m = 0; m < 10; m++) check($sformatf("fc2 logit m%0d", m), $signed(logits[m]), $signed(glog[m]));
  end

  initial begin
    string golden, img;
    if (!$value$plusargs("GOLDEN=%s", golden)) golden = "../export/golden";
    repeat (3) @(posedge clk);
    rst <= 0;
    n_img = 0; n_pass = 0;
    for (int k = 0; k < 1000; k++) begin
      int fd;
      logic ok;
      img = $sformatf("%s/img%03d", golden, k);
      fd = $fopen({img, "/input.mem"}, "r");
      if (fd == 0) break;
      $fclose(fd);
      $readmemh({img, "/input.mem"}, g_in);
      $readmemh({img, "/conv1_acc.mem"}, ga0); $readmemh({img, "/conv1_pool.mem"}, gp0);
      $readmemh({img, "/conv2_acc.mem"}, ga1); $readmemh({img, "/conv2_pool.mem"}, gp1);
      $readmemh({img, "/conv3_acc.mem"}, ga2); $readmemh({img, "/conv3_pool.mem"}, gp2);
      $readmemh({img, "/fc1_acc.mem"}, gf1a);  $readmemh({img, "/fc1_act.mem"}, gf1q);
      $readmemh({img, "/fc2_logits.mem"}, glog);
      fd = $fopen({img, "/label.txt"}, "r");
      void'($fscanf(fd, "label %d\npred %d", glabel, gpred));
      $fclose(fd);
      n_chk = 0; n_bad = 0; shown = 0;
      for (int row = 0; row < 96; row++) begin
        @(posedge clk);
        ldw_en <= 1; ldw_row <= 7'(row);
        for (int x = 0; x < 32; x++) ldw_data[x*8 +: 8] <= 8'(g_in[row * 32 + x]);
      end
      @(posedge clk) ldw_en <= 0;
      @(posedge clk) start <= 1;
      @(posedge clk) start <= 0;
      @(posedge clk);                          // done of the previous image is cleared by now
      wait (done);
      @(negedge clk); @(negedge clk);
      ok = (n_bad == 0) && (n_chk == EXPECT) && (int'(pred) == gpred);
      n_img++; if (ok) n_pass++;
      $display("RESULT %s %s checks=%0d mismatches=%0d pred=%0d golden_pred=%0d cycles=%0d | conv1 %0d conv2 %0d conv3 %0d fc1 %0d fc2 %0d",
               img, ok ? "PASS" : "FAIL", n_chk, n_bad, pred, gpred, cycles,
               layer_cycles[0], layer_cycles[1], layer_cycles[2], layer_cycles[3], layer_cycles[4]);
    end
    $display("STAGE3 %0d of %0d images passed (%s)", n_pass, n_img, (n_pass == n_img && n_img > 0) ? "PASS" : "FAIL");
    $finish;
  end
endmodule
