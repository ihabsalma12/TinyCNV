// Minimal hls::stream for compiling FINN's HLS C++ with plain g++. Written for this check; it is not AMD's header.
#pragma once
#include <deque>
#include <cstddef>
namespace hls {
template<typename T, int D = 0> class stream {
	std::deque<T> q;
public:
	stream() {}
	stream(const char*) {}
	bool empty() const { return q.empty(); }
	bool full() const { return false; }
	size_t size() const { return q.size(); }
	T read() { T v = q.front(); q.pop_front(); return v; }
	void read(T& v) { v = read(); }
	bool read_nb(T& v) { if (q.empty()) return false; v = read(); return true; }
	void write(T const& v) { q.push_back(v); }
	bool write_nb(T const& v) { q.push_back(v); return true; }
	stream& operator>>(T& v) { v = read(); return *this; }
	stream& operator<<(T const& v) { write(v); return *this; }
};
}
