"""Step 4: collect everything Vivado needs into build/<option>/src, with no absolute paths.

  rtl/   Verilog of all layers, FINN's library files, and finn_design_wrapper.sv (plain top level, see netlist.py)
  mem/   weights and thresholds ($readmemh files). Paths in rtl/ start with @MEMDIR@; the build Tcl fills that in
  hls/   C++ and Tcl of the four Vitis HLS layers
  hlslib/ the open-source FINN headers that this C++ includes
  xdc/   FINN's implementation constraints per module
  finn_stitch/make_project_original.tcl   the Tcl that FINN itself would run to stitch the IP (reference only: Linux paths)
  standin/ hand-written replacements for the four HLS blocks, used only if there is no Vitis HLS
Usage: 04_package.py <option>
"""
import filecmp
import json
import os
import re
import shutil
import sys

from qonnx.core.modelwrapper import ModelWrapper
from qonnx.custom_op.registry import getCustomOp
from finn.transformation.fpgadataflow import create_stitched_ip as csi

from common import OUT, PART
from netlist import write_top

opt = sys.argv[1]
base = os.path.join(OUT, "build", opt)
src = os.path.join(base, "src")
shutil.rmtree(src, ignore_errors=True)
for d in ("rtl", "mem", "hls", "hlslib", "xdc", "finn_stitch"):
    os.makedirs(os.path.join(src, d))
FR = os.environ["FINN_ROOT"]
model = ModelWrapper(os.path.join(base, "hw_model.onnx"))


def params_first(s):
    """FINN's sliding window wrappers use two parameters in the port list and declare them only after it. Vivado's xvlog
    stops there (VRFC 10-3380) unless it runs with --relax. Declare them in the module header, with the same values."""
    m = re.search(r"^module (ConvolutionInputGenerator_rtl_\d+) \(\n", s, flags=re.M)
    if not m:
        return s
    names = ("IN_WIDTH_PADDED", "OUT_WIDTH_PADDED")
    val = {}
    for n in names:
        s, k = re.subn(rf"^parameter {n} = (\d+);\n", lambda x: val.__setitem__(n, x[1]) or "", s, flags=re.M)
        assert k == 1, n
    return s.replace(m[0], f"module {m[1]} #(\n" + ",\n".join(f"\tparameter {n} = {val[n]}" for n in names) + "\n) (\n", 1)


files = []
for n in model.graph.node:
    op = getCustomOp(n)
    cg = op.get_nodeattr("code_gen_dir_ipgen")
    if n.op_type.endswith("_hls"):
        d = os.path.join(src, "hls", n.name)
        shutil.copytree(cg, d)
        t = os.path.join(d, f"hls_syn_{n.name}.tcl")
        s = open(t).read().replace(cg, ".").replace("$::env(FINN_ROOT)/deps/finn-hlslib", "../../hlslib/finn-hlslib") \
            .replace("$::env(FINN_ROOT)/custom_hls", "../../hlslib/custom_hls")
        assert "/tmp/" not in s and "FINN_ROOT" not in s
        open(t, "w", newline="\n").write(s)
        # what HLSSynthIP would record after running Vitis HLS (needed only to write make_project.tcl)
        ip = os.path.join(cg, f"project_{n.name}", "sol1", "impl", "ip")
        os.makedirs(ip, exist_ok=True)
        op.set_nodeattr("ipgen_path", os.path.join(cg, f"project_{n.name}"))
        op.set_nodeattr("ip_path", ip)
        op.set_nodeattr("ip_vlnv", f"xilinx.com:hls:{n.name}:1.0")
    else:
        files += [c.split()[-1] for c in op.code_generation_ipi() if c.startswith("add_files")]
        for f in sorted(os.listdir(cg)):
            if f.endswith(".dat"):
                shutil.copy(os.path.join(cg, f), os.path.join(src, "mem", f"{n.name}_{f}" if f == "memblock.dat" else f))
    for xdc, module in op.get_xdc_files():
        shutil.copy(xdc, os.path.join(src, "xdc", module + ".xdc"))

seen = {}
for f in dict.fromkeys(os.path.realpath(f) for f in files):
    b = os.path.basename(f)
    if b in seen:
        assert filecmp.cmp(f, seen[b], shallow=False), f"two different files named {b}"
        continue
    seen[b] = f
    s = open(f, encoding="utf-8").read()
    s = re.sub(r'"/tmp/finn_build/[^"]*?/code_gen_ipgen_([A-Za-z]+_rtl_\d+)_[^/"]*/memblock\.dat"', r'"@MEMDIR@/\1_memblock.dat"', s)
    # relative at first; CreateStitchedIP below makes it absolute in FINN's work folder, so a second run sees that form
    s = re.sub(r'"(?:\.|/tmp/finn_build/[^"]*?/code_gen_ipgen_[^/"]*)/(Thresholding_rtl_\d+_)"', r'"@MEMDIR@/\1"', s)
    assert "/tmp/" not in s, b
    s = params_first(s)
    open(os.path.join(src, "rtl", b), "w", encoding="utf-8", newline="\n").write(s)
write_top(model, os.path.join(src, "rtl", "finn_design_wrapper.sv"))

shutil.copytree(os.path.join(FR, "custom_hls"), os.path.join(src, "hlslib", "custom_hls"))
os.makedirs(os.path.join(src, "hlslib", "finn-hlslib"))
for f in os.listdir(os.path.join(FR, "deps", "finn-hlslib")):
    if f.endswith((".h", ".hpp")) or f.upper().startswith("LICENSE"):
        shutil.copy(os.path.join(FR, "deps", "finn-hlslib", f), os.path.join(src, "hlslib", "finn-hlslib", f))
shutil.copy(os.path.join(FR, "LICENSE.txt"), os.path.join(src, "FINN_LICENSE.txt"))


# FINN's own stitching script: let CreateStitchedIP write it, and stop where it would start Vivado
class Written(Exception):
    pass


def stop(cmd, cwd=None, **k):
    raise Written(cwd)


csi.run_tool = stop
try:
    model.transform(csi.CreateStitchedIP(PART, 5.0))
except Written as e:
    s = open(os.path.join(str(e), "make_project.tcl")).read()
    open(os.path.join(src, "finn_stitch", "make_project_original.tcl"), "w", newline="\n").write(s)
    print("make_project.tcl:", len(s.splitlines()), "lines")

layers = [{"name": n.name, "op": n.op_type} for n in model.graph.node]
io = {"hls_layers": [l["name"] for l in layers if l["op"].endswith("_hls")], "part": PART, "clk_ns": 5.0,
      "in_bits": getCustomOp(model.graph.node[0]).get_instream_width_padded(0),
      "in_shape": [int(v) for v in getCustomOp(model.graph.node[0]).get_folded_input_shape()],
      "out_bits": getCustomOp(model.graph.node[-1]).get_outstream_width_padded(0),
      "out_type": getCustomOp(model.graph.node[-1]).get_output_datatype().name,
      "pool": {n.name: [getCustomOp(n).get_nodeattr("IFMDim")[1], getCustomOp(n).get_nodeattr("Channels") // getCustomOp(n).get_nodeattr("PE"),
                        getCustomOp(n).get_nodeattr("PE")] for n in model.graph.node if n.op_type == "Pool_hls"},
      "add_in_bits": getCustomOp(model.get_nodes_by_op_type("ElementwiseAdd_hls")[0]).get_input_datatype(0).bitwidth(),
      "bias": [int(v) for v in model.get_initializer(model.get_nodes_by_op_type("ElementwiseAdd_hls")[0].input[1]).ravel()]}
json.dump(io, open(os.path.join(src, "design.json"), "w", newline="\n"), indent=1)

# Hand-written stand-ins for the four HLS blocks (sim/hls_standins.sv): for simulation here, or if there is no Vitis HLS
sd = os.path.join(src, "standin")
os.makedirs(sd)
shutil.copy(os.path.join(OUT, "sim", "hls_standins.sv"), sd)
ports = ("input ap_clk, input ap_rst_n, input [{i}:0] in0_V_TDATA, input in0_V_TVALID, output in0_V_TREADY, "
         "output [{o}:0] out0_V_TDATA, output out0_V_TVALID, input out0_V_TREADY")
with open(os.path.join(sd, "hls_wrappers.sv"), "w", newline="\n") as f:
    f.write("// NOT FINN output: these modules replace the four blocks that Vitis HLS would produce.\n")
    for name, (w, cf, pe) in io["pool"].items():
        b = 8 * ((4 * pe + 7) // 8) - 1
        f.write(f"module {name}({ports.format(i=b, o=b)});\n  maxpool2x2_standin #(.W({w}), .CF({cf}), .PE({pe})) core(.*);\nendmodule\n")
    ib, ob = io["add_in_bits"], int(io["out_type"][3:])
    f.write(f"module ElementwiseAdd_hls_0({ports.format(i=8*((ib+7)//8)-1, o=io['out_bits']-1)});\n"
            f"  biasadd_standin #(.N(10), .IB({ib}), .OB({ob}), .INIT_FILE(\"@MEMDIR@/bias.mem\")) core(.*);\nendmodule\n")
open(os.path.join(sd, "bias.mem"), "w", newline="\n").write("\n".join(f"{b & 0xffffffff:08x}" for b in io["bias"]) + "\n")
print({k: v for k, v in io.items() if k != "bias"}, "bias", io["bias"])
print(len(os.listdir(os.path.join(src, "rtl"))), "rtl files,", len(os.listdir(os.path.join(src, "mem"))), "mem files, xdc", os.listdir(os.path.join(src, "xdc")))
