"""TinyCNV model definitions for CMP627 Phase 1.

Two variants share one topology (spec section 2.1):
  * TinyCNV        - plain FP32 PyTorch model (GPU FP32 baseline)
  * TinyCNV_W4A4   - Brevitas QAT model: 8-bit unsigned input, 4-bit signed weights,
                     4-bit unsigned activations, 32-bit integer bias on the logits.
                     Built FINN-friendly (per-tensor scales, QuantReLU, pool after ReLU).

Both take images scaled to [0, 1] (x / 255) with NO mean/std normalisation, so the
8-bit RGB input stays an exact integer grid for the RTL and FINN flows. BatchNorm
learns the per-channel affine that normalisation would otherwise provide.

Every block is a named nn.Sequential (conv1, conv2, conv3, fc1, fc2) so the
benchmark can attach per-layer CUDA-event hooks to exactly the 5 spec layers.
"""
import torch
import torch.nn as nn

# Layer table used by workload.py and by the benchmark (single source of truth).
# kind, cin, cout, conv output H=W, pooled output H=W
LAYERS = [
    dict(name="conv1", kind="conv", cin=3,    cout=16, hw=32, pool_hw=16),
    dict(name="conv2", kind="conv", cin=16,   cout=32, hw=16, pool_hw=8),
    dict(name="conv3", kind="conv", cin=32,   cout=64, hw=8,  pool_hw=4),
    dict(name="fc1",   kind="fc",   cin=1024, cout=64),
    dict(name="fc2",   kind="fc",   cin=64,   cout=10),
]


def _conv_block(cin, cout):
    return nn.Sequential(
        nn.Conv2d(cin, cout, 3, padding=1, stride=1, bias=False),
        nn.BatchNorm2d(cout),
        nn.ReLU(inplace=True),
        nn.MaxPool2d(2, 2),
    )


class TinyCNV(nn.Module):
    """FP32 reference model."""

    def __init__(self, num_classes=10):
        super().__init__()
        self.conv1 = _conv_block(3, 16)
        self.conv2 = _conv_block(16, 32)
        self.conv3 = _conv_block(32, 64)
        self.fc1 = nn.Sequential(
            nn.Flatten(), nn.Linear(1024, 64, bias=False), nn.BatchNorm1d(64), nn.ReLU(inplace=True)
        )
        self.fc2 = nn.Sequential(nn.Linear(64, num_classes, bias=True))

    def forward(self, x):
        x = self.conv1(x)
        x = self.conv2(x)
        x = self.conv3(x)
        x = self.fc1(x)
        return self.fc2(x)


def build_w4a4(num_classes=10, wbits=4, abits=4, in_bits=8, brevitas_int32_bias=False):
    """Brevitas W4A4 QAT model (import is lazy so the FP32 path needs no Brevitas).

    brevitas_int32_bias=False (training, benchmarking): FC2 bias rounded explicitly.
    brevitas_int32_bias=True (QONNX export only): FC2 uses Brevitas' Int32Bias proxy, which
    the QONNX exporter understands. Both have the same parameters and the same arithmetic.
    """
    from brevitas.nn import QuantConv2d, QuantIdentity, QuantLinear, QuantReLU
    from brevitas.quant import Int8WeightPerTensorFloat, Int32Bias, Uint8ActPerTensorFloat

    class QuantLinearInt32Bias(QuantLinear):
        """QuantLinear whose bias is rounded to an integer on the accumulator grid.

        Same arithmetic as Brevitas' Int32Bias (bias_int = round(b / (s_in * s_w)), straight-
        through gradient), written out explicitly so it does not depend on Brevitas passing the
        input scale into its bias proxy, which fails with "Input scale required" on some
        installs. Parameter names (weight, bias) are unchanged, so FP32 and older W4A4
        checkpoints still load.
        """

        def forward(self, x):
            if not hasattr(x, "scale"):
                raise RuntimeError("fc2 needs a QuantTensor input (fc1's QuantReLU must return_quant_tensor)")
            wq = self.quant_weight()
            y = torch.nn.functional.linear(x.value, wq.value)      # exact integer products x scales
            s = (x.scale * wq.scale).reshape(-1)[0]
            b = self.bias / s
            b_int = b + (torch.round(b) - b).detach()                # round with straight-through grad
            return y + b_int * s

    def qconv(cin, cout):
        return nn.Sequential(
            QuantConv2d(cin, cout, 3, padding=1, bias=False,
                        weight_quant=Int8WeightPerTensorFloat, weight_bit_width=wbits),
            nn.BatchNorm2d(cout),
            QuantReLU(bit_width=abits, return_quant_tensor=True),
            nn.MaxPool2d(2, 2),
        )

    class TinyCNV_W4A4(nn.Module):
        def __init__(self):
            super().__init__()
            # 8-bit unsigned input quantiser: with x in [0,1] it learns scale ~1/255.
            self.inp = QuantIdentity(act_quant=Uint8ActPerTensorFloat, bit_width=in_bits,
                                     return_quant_tensor=True)
            self.conv1 = qconv(3, 16)
            self.conv2 = qconv(16, 32)
            self.conv3 = qconv(32, 64)
            self.fc1 = nn.Sequential(
                nn.Flatten(),
                QuantLinear(1024, 64, bias=False, weight_quant=Int8WeightPerTensorFloat,
                            weight_bit_width=wbits),
                nn.BatchNorm1d(64),
                QuantReLU(bit_width=abits, return_quant_tensor=True),
            )
            # Logits: 4-bit weights, 32-bit integer bias, integer accumulator output.
            if brevitas_int32_bias:
                fc2 = QuantLinear(64, num_classes, bias=True, weight_quant=Int8WeightPerTensorFloat,
                                  weight_bit_width=wbits, bias_quant=Int32Bias)
            else:
                fc2 = QuantLinearInt32Bias(64, num_classes, bias=True, weight_quant=Int8WeightPerTensorFloat,
                                           weight_bit_width=wbits)
            self.fc2 = nn.Sequential(fc2)

        def forward(self, x):
            x = self.inp(x)
            x = self.conv1(x)
            x = self.conv2(x)
            x = self.conv3(x)
            x = self.fc1(x)
            x = self.fc2(x)
            return x.value if hasattr(x, "value") else x

    return TinyCNV_W4A4()


def build_model(kind: str, **kw):
    if kind == "fp32":
        return TinyCNV()
    if kind == "w4a4":
        return build_w4a4(**kw)
    raise ValueError(f"unknown model kind {kind!r} (use fp32 or w4a4)")


if __name__ == "__main__":
    for kind in ("fp32", "w4a4"):
        m = build_model(kind).eval()
        y = m(torch.rand(2, 3, 32, 32))
        n = sum(p.numel() for p in m.parameters())
        print(f"{kind}: output {tuple(y.shape)}, learnable parameters {n:,}")
