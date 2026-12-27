"""Step 3: apply one folding option, size the FIFOs, write FINN's estimates and generate all hardware sources.

Usage: 03_build.py <option>      reads folding/<option>.json, writes build/<option>/

Vivado and Vitis HLS are not needed. FINN's two calls to them are replaced:
  * Vitis HLS: the C++ and Tcl of the HLS layers are generated and packaged, not run
  * Vivado:    FINN's own make_project.tcl is generated and packaged, not run
"""
import json
import logging
import os
import shutil
import sys

import numpy as np
from qonnx.core.modelwrapper import ModelWrapper
from qonnx.custom_op.registry import getCustomOp
import finn.builder.build_dataflow_config as build_cfg
from finn.builder import build_dataflow_steps as st
from finn.transformation.fpgadataflow import create_stitched_ip as csi

from common import OUT, PART
from netlist import write_top

logging.basicConfig(level=logging.WARNING)
opt = sys.argv[1]
clk_ns = 5.0
dst = os.path.join(OUT, "build", opt)
work = os.path.join("/tmp/finn_build", opt)
shutil.rmtree(work, ignore_errors=True)
os.makedirs(work)
os.environ["FINN_BUILD_DIR"] = work
shutil.rmtree(dst, ignore_errors=True)
os.makedirs(dst)

cfg = build_cfg.DataflowBuildConfig(
    output_dir=dst, synth_clk_period_ns=clk_ns, fpga_part=PART, standalone_thresholds=True,
    folding_config_file=os.path.join(OUT, "folding", f"{opt}.json"), minimize_bit_width=True,
    auto_fifo_depths=True, auto_fifo_strategy="heuristic_analytical",
    generate_outputs=[build_cfg.DataflowOutputType.ESTIMATE_REPORTS], save_intermediate_models=True)

model = ModelWrapper(os.path.join(OUT, "models", "02_streamlined.onnx"))
os.makedirs(os.path.join(dst, "intermediate_models"), exist_ok=True)
for f in (st.step_convert_to_hw, st.step_create_dataflow_partition, st.step_minimize_bit_width_datatype_only,
          st.step_specialize_layers, st.step_target_fps_parallelization, st.step_apply_folding_config,
          st.step_minimize_bit_width, st.step_set_fifo_depths, st.step_generate_estimate_reports, st.step_hw_codegen):
    model = f(model, cfg)
    if f is st.step_set_fifo_depths:
        # fc1 takes in one image, then stops reading while it reuses that image for all its outputs. The analytical
        # sizing gave the FIFO in front of it only 2 words in the 1/4 option, which stalled conv3 (18,213 cycles per
        # image in simulation instead of 12,288). Give that FIFO one full image in every option.
        fc1 = getCustomOp(model.get_node_from_name("MVAU_rtl_3"))
        fifo = model.find_producer(fc1.onnx_node.input[0])
        assert fifo.op_type == "StreamingFIFO_rtl"
        words = fc1.get_nodeattr("MW") // fc1.get_nodeattr("SIMD")
        old = getCustomOp(fifo).get_nodeattr("depth")
        getCustomOp(fifo).set_nodeattr("depth", max(old, words))
        cfg_path = os.path.join(dst, "final_hw_config.json")
        hw = json.load(open(cfg_path))
        hw[fifo.name]["depth"] = max(old, words)
        json.dump(hw, open(cfg_path, "w", newline="\n"), indent=2)
        print("FIFO before fc1:", old, "->", max(old, words))
    print("done", f.__name__, flush=True)
model.save(os.path.join(dst, "hw_model.onnx"))
for n in model.graph.node:
    op = getCustomOp(n)
    print(f"{n.name:32s} in {op.get_folded_input_shape()} out {op.get_folded_output_shape()} cycles {op.get_exp_cycles()}")
