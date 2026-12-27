// Power testbench (Track A/C ablation): drives tinycnv_top through its PORTS ONLY, so the same file
// simulates the RTL (Verilator, check) and Vivado's post-route functional netlist (xsim, SAIF dump).
// It runs NIMG real golden images back to back, checks each predicted class against the golden
// one, and prints the simulated window so energy per image can be computed from the power report.
//
//   plusargs : +GOLDEN=<export>/golden  +NIMG=<n>  (+MEM=<dir> for the RTL build)
//   defines  : NETLIST    instantiate the parameter-free funcsim netlist (xsim flow)
//              ZG, PACKV, PACKK, MEMDIR   as in tb_tinycnv.sv (RTL flow only)
//   parameter: PERIOD_NS  clock period; MUST equal the constraint used for place and route,
//              because SAIF toggle rates are per unit time (set with xelab --generic_top).
//
// The SAIF window is the whole run: per image ~3,072 load cycles + 63,390 inference cycles + a few
// reset/handshake cycles. Energy per image = P x (window time / NIMG), image load included.
`timescale 1ns/1ps
module tb_power #(
  parameter real PERIOD_NS = 10.0
);
  logic        clk = 0, rst = 1, ld_en = 0, start = 0;
  logic [11:0] ld_addr = '0;
  logic [7:0]  ld_data = '0;
  logic        done;
  logic [3:0]  pred;
  logic [31:0] cycles;

`ifdef NETLIST
  tinycnv_top dut (.clk, .rst, .ld_en, .ld_addr, .ld_data, .start, .done, .pred, .cycles);
`else
  tinycnv_top #(.ZERO_GATE(`ZG), .STATS(1'b0), .DSP_PACK(`PACKV), .PACK_K(`PACKK), .MEM_DIR(`MEMDIR)) dut (
    .clk, .rst, .ld_en, .ld_addr, .ld_data, .start, .done, .pred, .cycles,
    .dbg_dr_valid(), .dbg_dr_layer(), .dbg_dr_m0(), .dbg_dr_y(), .dbg_dr_x(), .dbg_dr_acc(), .dbg_dr_act(),
    .dbg_wr_valid(), .dbg_wr_layer(), .dbg_wr_m(), .dbg_wr_y(), .dbg_wr_x(), .dbg_wr_data(), .dbg_wr_acc());
`endif

  always #(PERIOD_NS / 2.0) clk = ~clk;

  longint      window_cycles = 0;
  always @(posedge clk) window_cycles++;

  string       golden, img;
  int          nimg, fd, glabel, gpred, n_ok, n_bad;
  logic [7:0]  g_in [0:3071];
  longint      t0;

  initial begin
    if (!$value$plusargs("GOLDEN=%s", golden)) golden = "../export/golden";
    if (!$value$plusargs("NIMG=%d", nimg)) nimg = 4;
    n_ok = 0; n_bad = 0;
    t0 = window_cycles;
    for (int i = 0; i < nimg; i++) begin
      img = $sformatf("%s/img%03d", golden, i);
      $readmemh({img, "/input.mem"}, g_in);
      fd = $fopen({img, "/label.txt"}, "r");
      if (fd == 0) begin $display("POWER_TB missing %s", img); $finish; end
      void'($fscanf(fd, "label %d\npred %d", glabel, gpred));
      $fclose(fd);
      // reset between images (memories keep their contents; the image is reloaded below)
      @(posedge clk) rst <= 1;
      repeat (3) @(posedge clk);
      rst <= 0;
      for (int k = 0; k < 3072; k++) begin
        @(posedge clk);
        ld_en <= 1; ld_addr <= 12'(k); ld_data <= g_in[k];
      end
      @(posedge clk) ld_en <= 0;
      @(posedge clk) start <= 1;
      @(posedge clk) start <= 0;
      wait (done);
      @(negedge clk);
      if (pred == 4'(gpred)) n_ok++; else n_bad++;
      $display("POWER_TB img%03d pred=%0d golden_pred=%0d cycles=%0d %s", i, pred, gpred, cycles,
               (pred == 4'(gpred)) ? "ok" : "MISMATCH");
    end
    $display("POWER_TB_SUMMARY images=%0d ok=%0d bad=%0d window_cycles=%0d period_ns=%0.3f",
             nimg, n_ok, n_bad, window_cycles - t0, PERIOD_NS);
    $finish;
  end
endmodule
