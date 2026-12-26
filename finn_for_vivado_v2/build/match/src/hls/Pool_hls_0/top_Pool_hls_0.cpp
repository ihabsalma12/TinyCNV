
#define AP_INT_MAX_W 32
#include "tensor.hpp"

#include "pool.hpp"
#include "input_gen.hpp"

static constexpr unsigned PE = 8;
static constexpr unsigned CF = 2;
static constexpr unsigned H = 32;
static constexpr unsigned W = 32;
static constexpr unsigned KH = 2;
static constexpr unsigned KW = 2;
static constexpr unsigned SH = 2;
static constexpr unsigned SW = 2;
static constexpr unsigned OH = 16;
static constexpr unsigned OW = 16;

void Pool_hls_0(hls::stream<tensor<ap_uint<4>, 8>> &in0_V, hls::stream<tensor<ap_uint<4>, 8>> &out0_V)
{
#pragma HLS INTERFACE axis port=in0_V
#pragma HLS INTERFACE axis port=out0_V
#pragma HLS INTERFACE ap_ctrl_none port=return
#pragma HLS DATAFLOW disable_start_propagation
#pragma HLS dataflow disable_start_propagation
#pragma HLS aggregate variable=in0_V compact=bit
#pragma HLS aggregate variable=out0_V compact=bit
static hls::stream<flit_t<tensor<ap_uint<4>, 8>>>  feed("feed");
#pragma HLS stream depth=2 variable=feed
input_gen<2, H*W*CF, OH, SH*W*CF, OW, SW*CF, CF, 1, KH, W*CF, KW, CF>(in0_V, feed);
pool<MaxPool<tensor<ap_uint<4>, 8>>>(feed, out0_V);
}
