// System testbench: golden images streamed back to back through rc_axis_top as an AXI DMA would send
// them. +STALL=<p>: tvalid (and tready on the result side) is low in p % of the cycles.
// +NIMG=<n>: number of images (default 32). Define NETLIST to run Vivado's post-route netlist (power flow).
// PERIOD_NS must equal the place-and-route clock for SAIF.
// SAIF = 1 (power.tcl): $stop after the first result and after the last but one, so that only the steady state is
// recorded: one image computes while the next one loads.
// Checks every predicted class and image number, frame_err, and prints latency and interval.
`timescale 1ns/1ps
module tb_rc_axis #(parameter int DW = 128, parameter int FCK = 4, parameter int MULT = 2, parameter bit PINGPONG = 1, parameter real PERIOD_NS = 10.0, parameter bit SAIF = 0);
  logic clk = 0, rst = 1; always #(PERIOD_NS / 2.0) clk = ~clk;
  logic [DW-1:0] s_axis_tdata = '0; logic s_axis_tvalid = 0, s_axis_tready, s_axis_tlast = 0;
  logic [31:0] m_axis_tdata; logic m_axis_tvalid, m_axis_tready = 1, m_axis_tlast;
  logic [31:0] cnt_busy, cnt_starve, cnt_beats; logic frame_err;
  localparam int NI = 16, NMAX = 64, BEATS = 3072 * 8 / DW;
  int stall = 0, n_out = 0, bad = 0; longint t = 0, t_first = -1, t_rec = 0, t_out [NMAX];
  int nimg = 32;
`ifdef NETLIST
  // The inputs reach the netlist on the falling edge, so there is no race with its clock buffer.
  logic n_rst = 1, n_tvalid = 0, n_tlast = 0, n_mready = 1; logic [DW-1:0] n_tdata = '0;
  always @(negedge clk) begin
    n_rst <= rst; n_tvalid <= s_axis_tvalid; n_tlast <= s_axis_tlast; n_tdata <= s_axis_tdata; n_mready <= m_axis_tready;
  end
  rc_axis_top dut (.clk, .rst(n_rst), .s_axis_tdata(n_tdata), .s_axis_tvalid(n_tvalid), .s_axis_tready, .s_axis_tlast(n_tlast),
    .m_axis_tdata, .m_axis_tvalid, .m_axis_tready(n_mready), .m_axis_tlast, .cnt_busy, .cnt_starve, .cnt_beats, .frame_err);
  always @(posedge clk) if (t % 500 == 499) $display("PROGRESS cycle %0d of about %0d", t + 1, 3600 + 3315 * (nimg - 1));
`else
  rc_axis_top #(.MDIR(`MDIR), .FCK(FCK), .MULT(MULT), .DW(DW), .PINGPONG(PINGPONG)) dut (.*);
`endif
  logic [31:0] px [3072]; logic [7:0] im [NI][3072]; int gp [NI];
  always @(posedge clk) t <= t + 1;
  always @(posedge clk) m_axis_tready <= ($urandom_range(99) >= stall);
  always @(posedge clk) if (!rst && m_axis_tvalid && m_axis_tready) begin
    if (int'(m_axis_tdata[3:0]) != gp[n_out % NI] || int'(m_axis_tdata[31:4]) != n_out || !m_axis_tlast) bad++;
    t_out[n_out] = t; n_out++;
    if (SAIF && n_out == 1) begin t_rec = t; $stop; end
    if (SAIF && n_out == nimg - 1) begin
      $display("POWER_TB_SUMMARY images=%0d bad=%0d window_cycles=%0d", n_out - 1, bad, t - t_rec);
      $stop;
    end
  end
  always @(posedge clk) if (t > 10000 + 20000 * nimg) begin
    $display("AXIS TIMEOUT: only %0d of %0d images came out -> FAIL", n_out, nimg);
    $finish;
  end
  initial begin
    string g, d; int fd, lab;
    if (!$value$plusargs("GOLDEN=%s", g)) g = "../export/golden";
    void'($value$plusargs("STALL=%d", stall));
    void'($value$plusargs("NIMG=%d", nimg));
    if (nimg < 2 || nimg > NMAX) nimg = 32;
    for (int k = 0; k < NI; k++) begin
      d = $sformatf("%s/img%03d", g, k);
      $readmemh({d, "/input.mem"}, px); for (int i = 0; i < 3072; i++) im[k][i] = px[i][7:0];
      fd = $fopen({d, "/label.txt"}, "r"); void'($fscanf(fd, "label %d\npred %d", lab, gp[k])); $fclose(fd);
    end
    #200;                                    // past the global reset of a post-route netlist
    repeat (4) @(posedge clk); rst <= 0; @(posedge clk);
    for (int n = 0; n < nimg; n++)
      for (int b = 0; b < BEATS; b++) begin
        while ($urandom_range(99) < stall) begin s_axis_tvalid <= 0; @(posedge clk); end
        for (int i = 0; i < DW / 8; i++) s_axis_tdata[i*8 +: 8] <= im[n % NI][b * DW / 8 + i];
        s_axis_tvalid <= 1; s_axis_tlast <= (b == BEATS - 1);
        @(posedge clk); while (!s_axis_tready) @(posedge clk);
        if (t_first < 0) t_first = t;     // tvalid is cleared by the stall loop above or after the last beat
      end
    s_axis_tvalid <= 0;
    wait (n_out == nimg); repeat (5) @(posedge clk);
    $display("AXIS DW=%0d FCK=%0d MULT=%0d pingpong=%0d stall=%0d%% : %0d images, bad=%0d frame_err=%0d | first-image latency %0d, interval %.1f cycles, busy/img %0d, starve/img %0d -> %s",
      DW, FCK, MULT, PINGPONG, stall, n_out, bad, frame_err, t_out[0] - t_first, real'(t_out[nimg-1] - t_out[0]) / (nimg-1),
      cnt_busy / n_out, cnt_starve / n_out, (bad == 0 && !frame_err) ? "PASS" : "FAIL");
    $finish;
  end
endmodule
