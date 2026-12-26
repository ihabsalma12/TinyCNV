// Hand-written stand-ins for the only blocks that FINN generates as Vitis HLS C++ (max-pool and the final bias adder).
// They are NOT FINN output. They exist so that the whole design can be simulated without Vitis HLS.
// Same AXI-stream ports, data order and values as the FINN blocks; the exact cycle timing can differ slightly.

// 2x2 max-pool, stride 2. Stream order is row, column, channel fold; PE channels per word.
module maxpool2x2_standin #(
	int unsigned  W = 32, int unsigned  CF = 1, int unsigned  PE = 16, int unsigned  BITS = 4,
	localparam int unsigned  DW = PE*BITS, localparam int unsigned  AW = 8*((DW+7)/8)
)(
	input  logic  ap_clk, input  logic  ap_rst_n,
	input  logic [AW-1:0]  in0_V_TDATA,  input  logic  in0_V_TVALID,  output logic  in0_V_TREADY,
	output logic [AW-1:0]  out0_V_TDATA, output logic  out0_V_TVALID, input  logic  out0_V_TREADY
);
	localparam int unsigned  CB = CF > 1? $clog2(CF) : 1;
	localparam int unsigned  XB = $clog2(W);
	localparam int unsigned  LD = (W/2)*CF;
	localparam int unsigned  LB = LD > 1? $clog2(LD) : 1;

	logic [CB-1:0]  c = 0;
	logic [XB-1:0]  x = 0;
	logic           yodd = 0;
	logic [LB-1:0]  la = 0;          // line-buffer address = (x/2)*CF + c
	logic [LB-1:0]  la_base = 0;
	logic [DW-1:0]  hold[CF];        // left pixel of the pair
	logic [DW-1:0]  line[LD];        // pair maxima of the even row

	function automatic logic [DW-1:0] vmax(input logic [DW-1:0] a, input logic [DW-1:0] b);
		for(int unsigned p = 0; p < PE; p++)
			vmax[p*BITS +: BITS] = a[p*BITS +: BITS] > b[p*BITS +: BITS]? a[p*BITS +: BITS] : b[p*BITS +: BITS];
	endfunction

	logic           ovld = 0;
	logic [DW-1:0]  odat;
	assign  out0_V_TVALID = ovld;
	assign  out0_V_TDATA  = AW'(odat);
	assign  in0_V_TREADY  = !ovld || out0_V_TREADY;

	wire            take = in0_V_TVALID && in0_V_TREADY;
	wire [DW-1:0]   pair = vmax(hold[c], in0_V_TDATA[DW-1:0]);
	wire            clast = c == CB'(CF-1);
	wire            xlast = x == XB'(W-1);

	always_ff @(posedge ap_clk) begin
		if(take && !x[0])           hold[c]  <= in0_V_TDATA[DW-1:0];
		if(take && x[0] && !yodd)   line[la] <= pair;
		if(in0_V_TREADY)            odat     <= vmax(line[la], pair);
	end
	always_ff @(posedge ap_clk) begin
		if(!ap_rst_n) begin
			c <= 0; x <= 0; yodd <= 0; la <= 0; la_base <= 0; ovld <= 0;
		end
		else begin
			if(in0_V_TREADY)  ovld <= take && x[0] && yodd;
			if(take) begin
				c <= clast? '0 : c + 1'b1;
				if(!clast)  la <= la + 1'b1;
				else begin
					x <= xlast? '0 : x + 1'b1;
					if(xlast) begin
						yodd <= !yodd; la <= 0; la_base <= 0;
					end
					else if(x[0]) begin
						la <= la + 1'b1; la_base <= la + 1'b1;
					end
					else  la <= la_base;
				end
			end
		end
	end
endmodule

// Adds one constant per output channel. PE = 1 channel per word.
module biasadd_standin #(
	int unsigned  N = 10, int unsigned  IB = 14, int unsigned  OB = 15, parameter  INIT_FILE = "",
	localparam int unsigned  AI = 8*((IB+7)/8), localparam int unsigned  AO = 8*((OB+7)/8)
)(
	input  logic  ap_clk, input  logic  ap_rst_n,
	input  logic [AI-1:0]  in0_V_TDATA,  input  logic  in0_V_TVALID,  output logic  in0_V_TREADY,
	output logic [AO-1:0]  out0_V_TDATA, output logic  out0_V_TVALID, input  logic  out0_V_TREADY
);
	logic [31:0]  bias[N];           // 32-bit two's complement, one per line
	initial  $readmemh(INIT_FILE, bias);
	logic [$clog2(N)-1:0]  i = 0;
	logic  ovld = 0;
	logic signed [OB-1:0]  odat;
	assign  in0_V_TREADY  = !ovld || out0_V_TREADY;
	assign  out0_V_TVALID = ovld;
	assign  out0_V_TDATA  = AO'(odat);
	always_ff @(posedge ap_clk) begin
		if(in0_V_TREADY)  odat <= OB'($signed(in0_V_TDATA[IB-1:0]) + $signed(bias[i]));
		if(!ap_rst_n) begin
			i <= 0; ovld <= 0;
		end
		else if(in0_V_TREADY) begin
			ovld <= in0_V_TVALID;
			if(in0_V_TVALID)  i <= (32'(i) == N-1)? '0 : i + 1'b1;
		end
	end
endmodule
