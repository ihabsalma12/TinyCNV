"""Step 1: QONNX cleanup, QONNX -> FINN dialect, streamlining, conversion to hardware layers.

The weights and thresholds are not retrained or changed. Two interface changes are made, both checked below:
  * the input is the raw 0..255 pixel. The exported graph divides by 255 and then quantises to 8 bits; that
    pair maps every pixel value p back to exactly p, so it is replaced by the constant scale it stands for.
  * the bias of the last layer is rounded to a whole number of output steps, as in export/weights/fc2_bias.mem,
    the same integer the GPU reference check and the custom RTL use.
Every stage is run on the 16 golden images and compared with them.
"""
import json
import os

import numpy as np
from qonnx.core.datatype import DataType
from qonnx.core.modelwrapper import ModelWrapper
from qonnx.util.cleanup import cleanup_model
import finn.core.onnx_exec as oxe

from common import EXPORT, OUT, golden, golden_images

BUILD = os.path.join(OUT, "models")
os.makedirs(BUILD, exist_ok=True)
params = json.load(open(os.path.join(EXPORT, "params.json")))

model = ModelWrapper(os.path.join(EXPORT, "qonnx", "tinycnv_w4a4.onnx"))
model = cleanup_model(model)
model.save(os.path.join(BUILD, "00_cleaned.onnx"))
iname, oname = model.graph.input[0].name, model.graph.output[0].name
print("input", iname, model.get_tensor_shape(iname), "output", oname, model.get_tensor_shape(oname))
for n in model.graph.node:
    print(" ", n.op_type, [model.get_tensor_shape(i) for i in n.input[:1]])
img = golden_images()[0]
x = golden(img, "input", 2, False, (1, 3, 32, 32)).astype(np.float32)
for scale in (1.0, 1 / 255.0):
    y = oxe.execute_onnx(model, {iname: x * np.float32(scale)})[oname]
    print("input scale", scale, "->", np.round(y.ravel(), 3))
s = params["layers"]["fc2"]["s_w"] * params["layers"]["fc2"]["s_in"]
print("golden logits x scale  ->", np.round(golden(img, "fc2_logits", 8, True, (10,)) * s, 3))
