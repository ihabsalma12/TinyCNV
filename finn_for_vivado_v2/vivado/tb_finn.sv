// Streams the golden images through the FINN design and compares all 10 logits of every image.
// Works for the RTL and for the placed and routed netlist. vivado/common.tcl writes a copy with the values filled in.
`timescale 1ns/1ps
module tb_finn;
	localparam int  NIMG = 16;           // images to run (the 16 golden images repeat)
	localparam real PERIOD = 5.0;        // clock period in ns
	localparam bit  SAIF = 0;            // 1: call $stop before the last two images and at the end (power recording)

	logic         clk = 0, rst_n = 0;
	logic [23:0]  idat = '0;
	logic         ivld = 0;
	wire          irdy, ovld;
	wire  [15:0]  odat;
	finn_design_wrapper dut (
		.ap_clk(clk), .ap_rst_n(rst_n),
		.s_axis_0_tdata(idat), .s_axis_0_tvalid(ivld), .s_axis_0_tready(irdy),
		.m_axis_0_tdata(odat), .m_axis_0_tvalid(ovld), .m_axis_0_tready(1'b1)
	);

	logic [23:0]  x[16*1024];
	logic [15:0]  y[16*10];
	initial begin
		$readmemh("@GOLDEN@/input.mem", x);
		$readmemh("@GOLDEN@/logits.mem", y);
	end
	always #(PERIOD/2) clk = !clk;

	int  cyc = 0, nin = 0, nout = 0, bad = 0, badcls = 0, t_first = 0, idle = 0;
	int  t_out[NIMG];
	int  best, bestref, got, refv, gotmax, refmax;
	bit  fin = 0;
	string  verdict;
	// Inputs change on the falling edge, so the netlist never sees a race with the clock.
	always @(negedge clk) begin
		if(cyc > 60)  rst_n <= 1;            // 300 ns at 5 ns: after the global reset of the simulation library
		if(cyc > 100 && nin < NIMG*1024) begin
			ivld <= 1;  idat <= x[nin % (16*1024)];
		end
		else begin
			ivld <= 0;  idat <= '0;
		end
	end
	always @(posedge clk) begin
		cyc <= cyc + 1;
		idle <= idle + 1;
		if(ivld && irdy) begin
			if(nin == 0)  t_first = cyc;
			nin = nin + 1;
			idle <= 0;
		end
		if(rst_n && ovld === 1'b1 && !fin) begin
			// logits are 13-bit signed in the low bits; the padding bits have no meaning
			got  = int'($signed(odat[12:0]));
			refv = int'($signed(y[nout % 160]));
			if(nout % 10 == 0 || got  > gotmax) begin gotmax = got;  best    = nout % 10; end
			if(nout % 10 == 0 || refv > refmax) begin refmax = refv; bestref = nout % 10; end
			if(got != refv || $isunknown(odat[12:0])) begin
				if(bad < 10)  $display("MISMATCH image %0d logit %0d got %0d expected %0d", nout/10, nout%10, got, refv);
				bad = bad + 1;
			end
			if(nout % 10 == 9) begin
				t_out[nout/10] = cyc;
				$display("image %0d of %0d done", nout/10 + 1, NIMG);
				if(best != bestref)  badcls = badcls + 1;
				if(SAIF && nout/10 == NIMG-3)  $stop;
			end
			nout = nout + 1;
			idle <= 0;
			if(nout == NIMG*10) begin
				fin = 1;
				if(bad == 0)  verdict = "OK";  else  verdict = "FAIL";
				$display("SIM_RESULT %0s images=%0d logits_wrong=%0d classes_wrong=%0d first_image_latency_cycles=%0d cycles_per_image=%0d",
					verdict, NIMG, bad, badcls, t_out[0] - t_first + 1,
					NIMG > 1? (t_out[NIMG-1] - t_out[NIMG/2-1]) / (NIMG - NIMG/2) : 0);
				if(SAIF)  $stop;
				$finish;
			end
		end
		if(idle > 200000) begin
			$display("SIM_RESULT FAIL stuck: words in %0d, logits out %0d", nin, nout);
			$finish;
		end
	end
endmodule
