"""Print the nodes of an ONNX file with shapes, datatypes and small initialisers."""
import sys
from qonnx.core.modelwrapper import ModelWrapper
m = ModelWrapper(sys.argv[1])
for i in m.graph.input: print("IN ", i.name, m.get_tensor_shape(i.name), m.get_tensor_datatype(i.name))
for n in m.graph.node:
    print(n.op_type, n.name)
    for i in n.input:
        v = m.get_initializer(i)
        s = "" if v is None else f" init min={v.min():.6g} max={v.max():.6g}" if v.size else " init empty"
        print("    <-", i, m.get_tensor_shape(i), m.get_tensor_datatype(i), s)
    for o in n.output: print("    ->", o, m.get_tensor_shape(o), m.get_tensor_datatype(o))
for o in m.graph.output: print("OUT", o.name, m.get_tensor_shape(o.name), m.get_tensor_datatype(o.name))
