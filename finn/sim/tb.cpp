// Streams the golden images through the FINN design and compares the 10 logits of every image.
// argv: vectors.txt  images  mode   (mode 0: always ready, back to back; 1: random gaps and stalls)
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <memory>
#include <random>
#include <vector>
#include "Vfinn_design_wrapper.h"
#include "verilated.h"
double sc_time_stamp() { return 0; }
int main(int argc, char** argv) {
	Verilated::commandArgs(argc, argv);
	std::ifstream f(argv[1]);
	const int n_img = atoi(argv[2]), mode = atoi(argv[3]);
	int n; f >> n;
	std::vector<std::vector<int>> x(n, std::vector<int>(1024)), y(n, std::vector<int>(10));
	for (int i = 0; i < n; i++) { for (auto& v : x[i]) f >> v; for (auto& v : y[i]) f >> v; }
	if (!f) { printf("bad vector file\n"); return 2; }
	auto t = std::make_unique<Vfinn_design_wrapper>();
	std::mt19937 rng(1);
	long cyc = 0, in = 0, out = 0, bad = 0, wrong_class = 0;
	std::vector<long> t_in(n_img), t_last_in(n_img), t_out(n_img);
	std::vector<int> got(10);
	t->ap_rst_n = 0; t->s_axis_0_tvalid = 0; t->m_axis_0_tready = 0;
	for (int i = 0; i < 40; i++) { t->ap_clk = 0; t->eval(); t->ap_clk = 1; t->eval(); }
	t->ap_rst_n = 1;
	// let the weight streams start up before the first pixel, so that the latency does not include the reset
	for (int i = 0; i < 100; i++) { t->ap_clk = 0; t->eval(); t->ap_clk = 1; t->eval(); }
	bool vld = false;
	long idle = 0;
	while (out < 10L * n_img) {
		if (!vld && in < 1024L * n_img && (mode == 0 || rng() % 4)) vld = true;
		t->ap_clk = 0;
		t->s_axis_0_tvalid = vld;
		t->s_axis_0_tdata = vld ? x[(in / 1024) % n][in % 1024] : 0;
		t->m_axis_0_tready = mode == 0 || rng() % 3 == 0;
		t->eval();
		const bool ti = t->s_axis_0_tvalid && t->s_axis_0_tready, to = t->m_axis_0_tvalid && t->m_axis_0_tready;
		const int od = (int)(((t->m_axis_0_tdata & 0x1fff) ^ 0x1000)) - 0x1000;  // INT13 in the low 13 bits; the padding bits have no meaning
		t->ap_clk = 1; t->eval(); cyc++; idle++;
		if (ti) { if (in % 1024 == 0) t_in[in / 1024] = cyc; if (in % 1024 == 1023) t_last_in[in / 1024] = cyc; in++; vld = false; idle = 0; }
		if (to) {
			const long im = out / 10; const int k = out % 10; got[k] = od;
			if (od != y[im % n][k]) { if (bad++ < 10) printf("MISMATCH image %ld logit %d got %d expected %d\n", im, k, od, y[im % n][k]); }
			if (k == 9) {
				t_out[im] = cyc;
				int a = 0, b = 0;
				for (int j = 1; j < 10; j++) { if (got[j] > got[a]) a = j; if (y[im % n][j] > y[im % n][b]) b = j; }
				wrong_class += a != b;
			}
			out++; idle = 0;
		}
		if (idle > 200000) { printf("SIM_RESULT HANG in=%ld out=%ld cycles=%ld\n", in, out, cyc); return 1; }
	}
	t->final();
	const int h = n_img / 2;
	printf("SIM_RESULT %s mode=%d images=%d logits_wrong=%ld classes_wrong=%ld first_image_latency=%ld interval=%.1f\n",
	       bad ? "FAIL" : "OK", mode, n_img, bad, wrong_class, t_out[0] - t_in[0] + 1, n_img > 1 ? double(t_out[n_img - 1] - t_out[h - 1]) / (n_img - h) : 0.0);
	return bad != 0;
}
