// Memory interface around the core: AXI4-Stream in (pixels, from an AXI DMA reading DDR), AXI4-Stream
// out (one 32-bit result per image). This is the synthesis top for the complete accelerator.
//
//   s_axis : DW-bit beats, pixels in c*1024 + y*32 + x order, lowest byte first; 3,072 bytes per image
//            (192 beats at 128 bits). tlast is expected on the last beat of an image; frame_err goes
//            high (sticky) if it comes anywhere else.
//   m_axis : {image number [31:4], predicted class [3:0]}, tlast with every result.
// Ping-pong: two image buffers. The DMA fills one while the core computes from the other, so after the
// first image the load is hidden behind the computation. PINGPONG = 0 uses a single buffer (load, then
// compute, serially) for the ablation of that choice.
// Counters: busy = cycles the core computes; starve = cycles the core waits for pixels after the first
// image has started; beats = input beats accepted.
module rc_axis_top #(
  parameter string MDIR     = "mem",
  parameter int    FCK      = 4,
  parameter int    MULT     = 2,
  parameter int    DW       = 128,            // 32, 64, 128 or 256
  parameter bit    PINGPONG = 1'b1
) (
  input  logic          clk,
  input  logic          rst,
  input  logic [DW-1:0] s_axis_tdata,
  input  logic          s_axis_tvalid,
  output logic          s_axis_tready,
  input  logic          s_axis_tlast,
  output logic [31:0]   m_axis_tdata,
  output logic          m_axis_tvalid,
  input  logic          m_axis_tready,
  output logic          m_axis_tlast,
  output logic [31:0]   cnt_busy, cnt_starve, cnt_beats,
  output logic          frame_err
);
  localparam int BPR = 256 / DW;              // beats per 32-pixel row
  // ---------------------------------------------------------------- input: pack beats into rows
  logic [1:0]   full;                          // buffer holds a complete image
  logic         wb, rb;                        // buffer being written / read
  logic [6:0]   row;
  logic [3:0]   bt;
  logic [255:0] sh;
  logic         ldw_en, ldw_bank;
  logic [6:0]   ldw_row;
  logic         beat, last_bt, last_row;
  assign s_axis_tready = !full[wb] && !rst;
  assign beat     = s_axis_tvalid && s_axis_tready;
  assign last_bt  = (int'(bt) == BPR - 1);
  assign last_row = (row == 7'd95);
  logic core_start, core_done, core_busy, take;
  logic [3:0] pred;
  always_ff @(posedge clk) begin
    ldw_en <= 1'b0;
    if (rst) begin
      full <= '0; wb <= 1'b0; row <= '0; bt <= '0; cnt_beats <= '0; frame_err <= 1'b0;
    end else begin
      if (take) full[rb] <= 1'b0;
      if (beat) begin
        cnt_beats <= cnt_beats + 1;
        sh[int'(bt) * DW +: DW] <= s_axis_tdata;
        if (s_axis_tlast != (last_bt && last_row)) frame_err <= 1'b1;
        bt <= last_bt ? 4'd0 : bt + 4'd1;
        if (last_bt) begin
          ldw_en <= 1'b1; ldw_row <= row; ldw_bank <= wb;
          row <= last_row ? 7'd0 : row + 7'd1;
          if (last_row) begin full[wb] <= 1'b1; if (PINGPONG) wb <= !wb; end
        end
      end
    end
  end
  // ---------------------------------------------------------------- core control and result
  logic [27:0] img_no;
  logic        started, out_free;
  assign out_free   = !m_axis_tvalid || m_axis_tready;
  assign core_start = !core_busy && full[rb] && out_free && !ldw_en;    // !ldw_en: last row is in the buffer
  assign take       = core_busy && core_done;
  assign m_axis_tlast = 1'b1;
  always_ff @(posedge clk) begin
    if (rst) begin
      core_busy <= 1'b0; rb <= 1'b0; m_axis_tvalid <= 1'b0; img_no <= '0; started <= 1'b0;
      cnt_busy <= '0; cnt_starve <= '0;
    end else begin
      if (m_axis_tvalid && m_axis_tready) m_axis_tvalid <= 1'b0;
      if (core_start) begin core_busy <= 1'b1; started <= 1'b1; end
      if (take) begin
        core_busy <= 1'b0; if (PINGPONG) rb <= !rb;
        m_axis_tdata <= {img_no, pred}; m_axis_tvalid <= 1'b1; img_no <= img_no + 1;
      end
      if (core_busy) cnt_busy <= cnt_busy + 1;
      if (started && !core_busy && !full[rb]) cnt_starve <= cnt_starve + 1;
    end
  end
  logic done_l, done_q;                        // done stays high until the next start: use its rising edge
  always_ff @(posedge clk) done_q <= rst ? 1'b0 : done_l;
  assign core_done = done_l && !done_q;
  rc_top #(.MDIR(MDIR), .FCK(FCK), .MULT(MULT)) u_core (
    .clk, .rst, .ldw_en, .ldw_bank, .ldw_row, .ldw_data(sh), .start(core_start), .img_bank(rb),
    .done(done_l), .pred, .cycles(),
    .layer_cycles(), .dr_valid(), .dr_layer(), .dr_j(), .dr_py0(), .dr_q(), .acc_valid(), .acc_all(),
    .fc1_valid(), .fc1_acc(), .fc1_act(), .fc2_valid(), .logits());
endmodule
