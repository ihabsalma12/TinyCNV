// Bit-accurate testbench (spec Step 2.2(d)).
// Loads one golden image directory (+IMG=<dir>), runs the accelerator and checks, against
// the golden integer tensors from export.py / int_ref.py:
//   conv1..3 : every accumulator (before requantisation) and every 4-bit activation as it
//              is drained, and every pooled value as it is written back
//   fc1      : every accumulator and activation;  fc2 : every logit;  final prediction.
// Prints per-layer cycle counts measured from the RTL state machine, and per-layer
// zero-operand counts from rtl/zg_stats.sv (ZSTAT lines, checked by scripts/zero_stats.py).
// pe_skip counts, independently of zg_stats, the PEs whose register update pe.sv actually
// suppresses (live == 0); it must equal the zg_stats gated count when ZERO_GATE = 1 and be 0 otherwise.
`timescale 1ns/1ps
module tb_tinycnv;
  localparam int ROWS = 8, COLS = 8;
  logic clk = 0, rst = 1, ld_en = 0, start = 0;
  logic [11:0] ld_addr;
  logic [7:0]  ld_data;
  logic done;
  logic [3:0] pred;
  logic [31:0] cycles;
  logic dr_v, wr_v;
  logic [2:0] dr_l, wr_l;
  logic [15:0] dr_m0, dr_y, dr_x, wr_m, wr_y, wr_x;
  logic signed [ROWS-1:0][31:0] dr_acc;
  logic [ROWS-1:0][3:0] dr_act;
  logic signed [31:0] wr_data, wr_acc;

  string memdir, img;
  initial begin
    if (!$value$plusargs("MEM=%s", memdir)) memdir = "mem";
    if (!$value$plusargs("IMG=%s", img)) img = "../export_example_random/golden/img000";
  end

  tinycnv_top #(.ROWS(ROWS), .COLS(COLS), .ZERO_GATE(`ZG), .STATS(1'b1), .DSP_PACK(`PACKV), .PACK_K(`PACKK), .MEM_DIR(`MEMDIR)) dut (
    .clk, .rst, .ld_en, .ld_addr, .ld_data, .start, .done, .pred, .cycles,
    .dbg_dr_valid(dr_v), .dbg_dr_layer(dr_l), .dbg_dr_m0(dr_m0), .dbg_dr_y(dr_y), .dbg_dr_x(dr_x),
    .dbg_dr_acc(dr_acc), .dbg_dr_act(dr_act),
    .dbg_wr_valid(wr_v), .dbg_wr_layer(wr_l), .dbg_wr_m(wr_m), .dbg_wr_y(wr_y), .dbg_wr_x(wr_x),
    .dbg_wr_data(wr_data), .dbg_wr_acc(wr_acc));

  always #5 clk = ~clk;

  // golden tensors
  logic [31:0] g_in [3072];
  logic [31:0] g_acc0[16384], g_act0[16384], g_pool0[4096];
  logic [31:0] g_acc1[8192],  g_act1[8192],  g_pool1[2048];
  logic [31:0] g_acc2[4096],  g_act2[4096],  g_pool2[1024];
  function automatic logic [31:0] gacc(int l, int i);
    return (l == 0) ? g_acc0[i] : (l == 1) ? g_acc1[i] : g_acc2[i];
  endfunction
  function automatic logic [31:0] gact(int l, int i);
    return (l == 0) ? g_act0[i] : (l == 1) ? g_act1[i] : g_act2[i];
  endfunction
  function automatic logic [31:0] gpool(int l, int i);
    return (l == 0) ? g_pool0[i] : (l == 1) ? g_pool1[i] : g_pool2[i];
  endfunction
  logic [31:0] g_fc1acc[64], g_fc1act[64], g_logit[10];
  int M_ [5]  = '{16, 32, 64, 64, 10};
  int HW_ [3] = '{32, 16, 8};

  int n_chk[6], n_bad[6];      // 0..2 conv drain, 3 conv pool, 4 fc1, 5 fc2
  int lay_cyc[5];
  int gpred, glabel, fd, shown;

  task automatic report(input int cat, input string what, input longint got, input longint exp);
    n_chk[cat]++;
    if (got != exp) begin
      n_bad[cat]++;
      if (shown < 10) begin $display("  MISMATCH %s got %0d expected %0d", what, got, exp); shown++; end
    end
  endtask

  // sample combinational debug taps mid-cycle
  always @(negedge clk) begin
    if (dr_v) begin
      for (int i = 0; i < ROWS; i++) begin
        int m, idx;
        m = int'(dr_m0) + i;
        if (m < M_[dr_l]) begin
          idx = (m * HW_[dr_l] + int'(dr_y)) * HW_[dr_l] + int'(dr_x);
          report(dr_l, $sformatf("L%0d acc m%0d y%0d x%0d", dr_l, m, dr_y, dr_x), dr_acc[i], $signed(gacc(int'(dr_l), idx)));
          report(dr_l, $sformatf("L%0d act m%0d y%0d x%0d", dr_l, m, dr_y, dr_x), dr_act[i], gact(int'(dr_l), idx));
        end
      end
    end
    if (wr_v) begin
      if (wr_l < 3) begin
        int oh, idx;
        oh = HW_[wr_l] / 2;
        idx = (int'(wr_m) * oh + int'(wr_y)) * oh + int'(wr_x);
        report(3, $sformatf("L%0d pool m%0d y%0d x%0d", wr_l, wr_m, wr_y, wr_x), wr_data, gpool(int'(wr_l), idx));
      end else if (wr_l == 3) begin
        report(4, $sformatf("fc1 acc m%0d", wr_m), wr_acc, $signed(g_fc1acc[wr_m]));
        report(4, $sformatf("fc1 act m%0d", wr_m), wr_data, g_fc1act[wr_m]);
      end else begin
        report(5, $sformatf("fc2 logit m%0d", wr_m), wr_data, $signed(g_logit[wr_m]));
      end
    end
  end

  // PEs skipped by the zero gate, read from every pe instance
  logic [ROWS-1:0][COLS-1:0] skip_bits;
`ifdef PACK
  // packed array: one gate per pair; it suppresses both rows of the pair
  for (genvar gp = 0; gp < ROWS / 2; gp++) begin : g_si
    for (genvar gj = 0; gj < COLS; gj++) begin : g_sj
      assign skip_bits[2 * gp][gj]     = dut.g_packed.u_pe.g_pair[gp].g_col[gj].u_pp.en && !dut.g_packed.u_pe.g_pair[gp].g_col[gj].u_pp.live;
      assign skip_bits[2 * gp + 1][gj] = dut.g_packed.u_pe.g_pair[gp].g_col[gj].u_pp.en && !dut.g_packed.u_pe.g_pair[gp].g_col[gj].u_pp.live;
    end
  end
`else
  for (genvar gi = 0; gi < ROWS; gi++) begin : g_si
    for (genvar gj = 0; gj < COLS; gj++) begin : g_sj
      assign skip_bits[gi][gj] = dut.g_base.u_pe.g_row[gi].g_col[gj].u_pe.en && !dut.g_base.u_pe.g_row[gi].g_col[gj].u_pe.live;
    end
  end
`endif
  longint pe_skip[5];
  always @(posedge clk) if (!rst) pe_skip[dut.g_stats.layer1] += $countones(skip_bits);

  // per-layer cycle counts from the RTL state machine
  always @(posedge clk) if (!rst && int'(dut.state) != 0 && int'(dut.state) != 7) lay_cyc[dut.layer]++;

  initial begin
    #1;
    $readmemh({img, "/input.mem"}, g_in);
    $readmemh({img, "/conv1_acc.mem"}, g_acc0);
    $readmemh({img, "/conv1_act.mem"}, g_act0);
    $readmemh({img, "/conv1_pool.mem"}, g_pool0);
    $readmemh({img, "/conv2_acc.mem"}, g_acc1);
    $readmemh({img, "/conv2_act.mem"}, g_act1);
    $readmemh({img, "/conv2_pool.mem"}, g_pool1);
    $readmemh({img, "/conv3_acc.mem"}, g_acc2);
    $readmemh({img, "/conv3_act.mem"}, g_act2);
    $readmemh({img, "/conv3_pool.mem"}, g_pool2);
    $readmemh({img, "/fc1_acc.mem"},    g_fc1acc);
    $readmemh({img, "/fc1_act.mem"},    g_fc1act);
    $readmemh({img, "/fc2_logits.mem"}, g_logit);
    fd = $fopen({img, "/label.txt"}, "r");
    void'($fscanf(fd, "label %d\npred %d", glabel, gpred));
    $fclose(fd);

    repeat (3) @(posedge clk);
    rst <= 0;
    for (int k = 0; k < 3072; k++) begin
      @(posedge clk);
      ld_en <= 1; ld_addr <= 12'(k); ld_data <= 8'(g_in[k]);
    end
    @(posedge clk) ld_en <= 0;
    @(posedge clk) start <= 1;
    @(posedge clk) start <= 0;
    wait (done);
    @(negedge clk);
    begin
      int tot_chk, tot_bad;
      tot_chk = 0; tot_bad = 0;
      for (int k = 0; k < 6; k++) begin tot_chk += n_chk[k]; tot_bad += n_bad[k]; end
      $display("checks: conv1 %0d/%0d conv2 %0d/%0d conv3 %0d/%0d pool %0d/%0d fc1 %0d/%0d fc2 %0d/%0d (bad/total)",
               n_bad[0], n_chk[0], n_bad[1], n_chk[1], n_bad[2], n_chk[2], n_bad[3], n_chk[3],
               n_bad[4], n_chk[4], n_bad[5], n_chk[5]);
      $display("cycles: total %0d | conv1 %0d conv2 %0d conv3 %0d fc1 %0d fc2 %0d",
               cycles, lay_cyc[0], lay_cyc[1], lay_cyc[2], lay_cyc[3], lay_cyc[4]);
      for (int l = 0; l < 5; l++)
        $display("ZSTAT %s L%0d en=%0d real=%0d pad0=%0d data0=%0d wz=%0d gated=%0d pe_skip=%0d", img, l,
                 dut.g_stats.u_st.en_cnt[l], dut.g_stats.u_st.real_cnt[l], dut.g_stats.u_st.pad0_cnt[l],
                 dut.g_stats.u_st.data0_cnt[l], dut.g_stats.u_st.wz_cnt[l], dut.g_stats.u_st.gated_cnt[l],
                 pe_skip[l]);
      $display("RESULT %s %s checks=%0d mismatches=%0d pred=%0d golden_pred=%0d cycles=%0d",
               img, (tot_bad == 0 && pred == 4'(gpred)) ? "PASS" : "FAIL", tot_chk, tot_bad, pred, gpred, cycles);
    end
    $finish;
  end

  initial begin
    #50_000_000;
    $display("RESULT TIMEOUT");
    $finish;
  end
endmodule
