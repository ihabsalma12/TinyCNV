// Streams CIFAR-10 test images back to back through the FINN design; compares all 10 logits with the reference model.
// argv: vec_dir start count
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <memory>
#include <string>
#include <vector>
#include "Vfinn_design_wrapper.h"
#include "verilated.h"
double sc_time_stamp() { return 0; }
int main(int argc, char** argv) {
	Verilated::commandArgs(argc, argv);
	const std::string d = argv[1]; const long start = atol(argv[2]), n = atol(argv[3]);
	std::vector<unsigned char> px(n * 3072);
	std::ifstream fi(d + "/inputs.bin", std::ios::binary); fi.seekg(start * 3072); fi.read((char*)px.data(), px.size());
	std::ifstream fe(d + "/expected.txt"); std::string line; for (long i = 0; i < start; i++) std::getline(fe, line);
	std::vector<int> lab(n), rp(n), y(n * 10);
	for (long i = 0; i < n; i++) { fe >> lab[i] >> rp[i]; for (int k = 0; k < 10; k++) fe >> y[i*10+k]; }
	if (!fi || !fe) { printf("ERROR bad vector files\n"); return 2; }
	auto t = std::make_unique<Vfinn_design_wrapper>();
	long cyc = 0, in = 0, out = 0, badl = 0, match = 0, corr = 0, rcorr = 0, idle = 0, first = 0, last = 0; int got[10], bi = 0;
	t->ap_rst_n = 0; t->s_axis_0_tvalid = 0; t->m_axis_0_tready = 1;
	for (int i = 0; i < 140; i++) { if (i == 40) t->ap_rst_n = 1; t->ap_clk = 0; t->eval(); t->ap_clk = 1; t->eval(); }
	while (out < 10 * n) {
		t->ap_clk = 0; const bool v = in < 1024 * n; t->s_axis_0_tvalid = v;
		if (v) { const unsigned char* p = &px[(in / 1024) * 3072 + in % 1024]; t->s_axis_0_tdata = p[0] | p[1024] << 8 | p[2048] << 16; } else t->s_axis_0_tdata = 0;
		t->eval(); const bool ti = v && t->s_axis_0_tready, to = t->m_axis_0_tvalid;
		const int od = (int)((t->m_axis_0_tdata & 0x1fff) ^ 0x1000) - 0x1000;
		t->ap_clk = 1; t->eval(); cyc++; idle++;
		if (ti) { in++; idle = 0; }
		if (to) {
			const long im = out / 10; const int k = out % 10; got[k] = od; if (k == 0) bi = 0;
			if (od != y[out]) { bi++; badl++; }
			if (k == 9) {
				int a = 0; for (int j = 1; j < 10; j++) if (got[j] > got[a]) a = j;
				if (bi || a != rp[im]) { if (im - match < 10) printf("MISMATCH image %ld: design class %d reference %d, %d of 10 logits differ\n", start + im, a, rp[im], bi); } else match++;
				corr += a == lab[im]; rcorr += rp[im] == lab[im];
				if (im == 0) first = cyc; last = cyc;
				if ((im + 1) % 100 == 0) { printf("progress %ld images, %ld match\n", im + 1, match); fflush(stdout); }
			}
			out++; idle = 0;
		}
		if (idle > 200000) { printf("ERROR stuck in=%ld out=%ld\n", in, out); return 1; }
	}
	t->final();
	printf("RESULT start=%ld images=%ld match=%ld wrong_logits=%ld design_correct=%ld ref_correct=%ld interval=%.1f\n", start, n, match, badl, corr, rcorr, n > 1 ? double(last - first) / (n - 1) : 0.0);
	return match != n;
}
