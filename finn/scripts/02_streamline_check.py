"""Step 2: streamline the cleaned model and prove it still gives the golden answers.

Not retrained; two interface changes, both checked here:
  * input = raw 0..255 pixel. The exported graph takes pixel/255 and quantises it to 8 bits, which maps every
    pixel value p back to exactly p (checked for all 256 values). So the quantiser becomes a constant scale.
  * the last layer's bias is rounded to whole output steps, i.e. export/weights/fc2_bias.mem, the same integers
    used by the integer reference and by the custom RTL.
"""
import json
import os
import sys

import numpy as np
from qonnx.core.datatype import DataType
from qonnx.core.modelwrapper import ModelWrapper
import finn.builder.build_dataflow_config as build_cfg
from finn.builder import build_dataflow_steps as st
import finn.core.onnx_exec as oxe

from common import OUT, PART, EXPORT, golden, golden_images, read_mem

M = os.path.join(OUT, "models")
cfg = build_cfg.DataflowBuildConfig(output_dir="/tmp/out", synth_clk_period_ns=5.0, fpga_part=PART,
                                    generate_outputs=[], standalone_thresholds=True)
p = json.load(open(os.path.join(EXPORT, "params.json")))
s_in = p["scales"]["input"]
codes = np.arange(256)
assert np.array_equal(np.clip(np.round(codes / 255.0 / s_in), 0, 255), codes), "input scale is not pixel-exact"
print("input quantiser: all 256 pixel values map to themselves")

model = ModelWrapper(os.path.join(M, "00_cleaned.onnx"))
iname = model.graph.input[0].name

# replace "Quant(pixel/255)" by "pixel * s_in"
q = model.find_consumer(iname)
assert q.op_type == "Quant", q.op_type
from onnx import helper  # noqa: E402
scale_name = "input_pixel_scale"
model.set_initializer(scale_name, np.asarray(s_in, dtype=np.float32))
mul = helper.make_node("Mul", [iname, scale_name], [q.output[0]], name="PixelScale")
model.graph.node.insert(0, mul)
model.graph.node.remove(q)
model.set_tensor_datatype(iname, DataType["UINT8"])



def gemm_to_matmul(model):
    """y = x * W^T + b  ->  MatMul + Add. qonnx's own GemmToMatMul fails on a Gemm without bias (fc1).
    The weight quantisers are per tensor (one scale), so transposing their float input is exact."""
    from qonnx.transformation.infer_shapes import InferShapes
    for n in [n for n in model.graph.node if n.op_type == "Gemm"]:
        a = {x.name: helper.get_attribute_value(x) for x in n.attribute}
        assert a.get("transB", 0) == 1 and a.get("transA", 0) == 0 and a.get("alpha", 1.0) == 1.0 == a.get("beta", 1.0)
        wq = model.find_producer(n.input[1])
        w = model.get_initializer(wq.input[0])
        assert wq.op_type == "Quant" and w is not None and model.get_initializer(wq.input[1]).size == 1
        model.set_initializer(wq.input[0], w.T.copy())
        model.set_tensor_shape(wq.output[0], w.T.shape)
        has_b = len(n.input) > 2 and n.input[2] != ""
        mid = n.output[0] + "_mm" if has_b else n.output[0]
        new = [helper.make_node("MatMul", [n.input[0], n.input[1]], [mid], name=n.name + "_MatMul")]
        if has_b:
            new.append(helper.make_node("Add", [mid, n.input[2]], [n.output[0]], name=n.name + "_Add"))
        i = list(model.graph.node).index(n)
        model.graph.node.remove(n)
        for k, m in enumerate(new):
            model.graph.node.insert(i + k, m)
    return model.transform(InferShapes())


model = gemm_to_matmul(model)
for f in (st.step_qonnx_to_finn, st.step_tidy_up, st.step_streamline):
    model = f(model, cfg)
model.save(os.path.join(M, "01_streamlined_raw.onnx"))
print([n.op_type for n in model.graph.node])

# ------------------------------------------------------------------ last layer: integer bias, scale moved to the end
mul = model.get_nodes_by_op_type("Mul")[0]
add = model.get_nodes_by_op_type("Add")[0]
scale = float(model.get_initializer(mul.input[1]))
bias_f = model.get_initializer(add.input[1]) / scale
bias_i = np.round(bias_f)
W = os.path.join(EXPORT, "weights")
assert np.array_equal(bias_i, read_mem(os.path.join(W, "fc2_bias.mem"), 8, True)), "bias differs from fc2_bias.mem"
print("fc2 bias / scale: largest rounding step", float(np.abs(bias_f - bias_i).max()), "output steps; equals fc2_bias.mem")
acc, out = mul.input[0], add.output[0]
model.graph.node.remove(mul)
model.graph.node.remove(add)
model.set_initializer("fc2_bias_int", bias_i.astype(np.float32).reshape(1, 10))
model.set_tensor_datatype("fc2_bias_int", DataType["INT8"])
model.graph.node.append(helper.make_node("Add", [acc, "fc2_bias_int"], ["logits_int"], name="Add_bias"))
model.set_tensor_shape("logits_int", [1, 10])
model.set_tensor_datatype("logits_int", DataType["INT32"])
model.graph.output[0].name = "logits_int"
model.graph.node  # the constant output scale does not change the ranking, so it is left out (see README)
for vi in list(model.graph.value_info):
    if vi.name == "logits_int":
        model.graph.value_info.remove(vi)
iname, oname = model.graph.input[0].name, model.graph.output[0].name

# ------------------------------------------------------------------ parameters equal the exported integer files
names = ["conv1", "conv2", "conv3", "fc1", "fc2"]
mms, mts = model.get_nodes_by_op_type("MatMul"), model.get_nodes_by_op_type("MultiThreshold")
ok = True
for name, mm in zip(names, mms):
    w = model.get_initializer(mm.input[1])                       # [inputs, outputs]
    shp = p["layers"][name]["weight_shape"]
    ref = read_mem(os.path.join(W, f"{name}_w.mem"), 1, True).reshape(shp)
    ref = ref.transpose(2, 3, 1, 0).reshape(-1, shp[0]) if len(shp) == 4 else ref.T      # im2col order: kh, kw, channel
    same = np.array_equal(w, ref)
    ok &= same
    print(f"{name}: {w.size} weights", "identical" if same else "DIFFERENT")
for name, mt in zip(names, mts):
    t = np.ceil(model.get_initializer(mt.input[1]))
    ref = read_mem(os.path.join(W, f"{name}_thr.mem"), 8, True).reshape(t.shape)
    d = int((t != ref).sum())
    assert not read_mem(os.path.join(W, f"{name}_dir.mem"), 1, False).any()
    print(f"{name}: {t.size} thresholds, {d} different from the exported integer thresholds")
    if d:
        i = np.argwhere(t != ref)
        for r, c in i[:10]:
            print("   ", r, c, "FINN float", float(model.get_initializer(mt.input[1])[r, c]), "export", int(ref[r, c]))

# ------------------------------------------------------------------ layer by layer against the golden images
model.save(os.path.join(M, "02_streamlined.onnx"))
bad = checked = 0
pred_ok = 0
xs, ys = [], []
for img in golden_images():
    x = golden(img, "input", 2, False, (1, 3, 32, 32)).astype(np.float32)
    ctx = oxe.execute_onnx(model, {iname: x}, return_full_exec_context=True)
    dims = {"conv1": (16, 32), "conv2": (32, 16), "conv3": (64, 8)}
    for k, (name, mm) in enumerate(zip(names, mms)):
        if name == "fc2":
            break
        pairs = [(mm.output[0], "acc", 8, True), (mts[k].output[0], "act", 1, False)]
        for tensor, kind, dg, sg in pairs:
            got = ctx[tensor]
            if name in dims:
                c, h = dims[name]
                ref = golden(img, f"{name}_{kind}", dg, sg, (c, h, h)).transpose(1, 2, 0)
            else:
                ref = golden(img, f"{name}_{kind}", dg, sg, (64,))
            checked += 1
            bad += not np.array_equal(got.reshape(ref.shape), ref)
    logits = ctx[oname].reshape(10)
    ref = golden(img, "fc2_logits", 8, True, (10,))
    checked += 1
    bad += not np.array_equal(logits, ref)
    pred_ok += int(logits.argmax() == ref.argmax())
    xs.append(x[0]); ys.append(ref)
print(f"golden comparison: {checked - bad} of {checked} layer outputs identical, {pred_ok}/16 predictions identical")
np.savez(os.path.join(M, "golden_io.npz"), x=np.stack(xs).astype(np.uint8), logits=np.stack(ys).astype(np.int32))
sys.exit(0 if ok and not bad else 1)
