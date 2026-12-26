// On-chip memories (all synchronous-read, so Vivado maps them to BRAM).

// Read-only memory initialised from a $readmemh file (weights, thresholds).
module rom_sync #(
  parameter int    WIDTH = 4,
  parameter int    DEPTH = 1024,
  parameter string FILE  = ""
) (
  input  logic                     clk,
  input  logic [$clog2(DEPTH)-1:0] addr,
  output logic [WIDTH-1:0]         dout
);
  logic [WIDTH-1:0] mem [DEPTH];
  initial $readmemh(FILE, mem);
  always_ff @(posedge clk) dout <= mem[addr];
endmodule

// Feature-map buffer: NB banks, each a simple dual-port RAM (1 read + 1 write).
// Banks are selected by x mod NB, so NB consecutive pixels of one row are read in one cycle.
module act_buf #(
  parameter int NB    = 8,
  parameter int DEPTH = 512
) (
  input  logic                              clk,
  input  logic [NB-1:0][$clog2(DEPTH)-1:0]  raddr,
  output logic [NB-1:0][7:0]                rdata,
  input  logic                              we,
  input  logic [$clog2(NB)-1:0]             wbank,
  input  logic [$clog2(DEPTH)-1:0]          waddr,
  input  logic [7:0]                        wdata
);
  for (genvar b = 0; b < NB; b++) begin : g_bank
    logic [7:0] mem [DEPTH];
    always_ff @(posedge clk) begin
      if (we && wbank == b[$clog2(NB)-1:0]) mem[waddr] <= wdata;
      rdata[b] <= mem[raddr[b]];
    end
  end
endmodule
