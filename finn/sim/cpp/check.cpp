// Runs one FINN HLS top function on golden data. -DTOP_FILE, -DTOP, -DIN_T, -DOUT_T, -DPES are set by 06_hls_cpp_check.py
#include TOP_FILE
#include <cstdio>
int main(int argc, char** argv) {
	std::ifstream f(argv[1]);
	size_t n_in, n_out; f >> n_in >> n_out;
	hls::stream<tensor<IN_T, PES>> in; hls::stream<tensor<OUT_T, PES>> out;
	for (size_t i = 0; i < n_in; i++) { tensor<IN_T, PES> t; for (unsigned p = 0; p < PES; p++) { int v; f >> v; t[p] = IN_T(v); } in.write(t); }
	size_t calls = 0;
	for (; out.size() < n_out && calls < 20 * n_in + 10000; calls++) TOP(in, out);
	for (int i = 0; i < 1000; i++) TOP(in, out);              // must not produce extra words
	size_t got = out.size(), bad = 0;
	for (size_t i = 0; i < n_out && !out.empty(); i++) { auto t = out.read(); for (unsigned p = 0; p < PES; p++) { int v; f >> v; bad += int(OUT_T(t[p])) != v; } }
	bool ok = f && got == n_out && bad == 0;
	printf("%s words_out=%zu expected=%zu wrong_values=%zu\n", ok ? "OK" : "FAIL", got, n_out, bad);
	return !ok;
}
