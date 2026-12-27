"""FINN's own complete flow, for a Linux computer with Vivado and Vitis HLS 2024.2 or later.

It starts from our streamlined model with our chosen folding and FIFO depths, and then lets FINN do everything:
C++ simulation (cppsim), HLS, IP stitching, simulation of the stitched IP, and synthesis with place and route.
Only the steps before Vitis HLS were tried on our computer (--dry). The rest has never been run.

Inside the FINN container (see README):   python official_finn_build.py <match|half|quarter> [--dry]
"""
import os
import sys

import numpy as np
import finn.builder.build_dataflow as build
import finn.builder.build_dataflow_config as c

FINN_DIR = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
opt, dry = sys.argv[1], "--dry" in sys.argv
out = os.path.join(os.environ.get("FINN_OUT_DIR", FINN_DIR), "official_" + opt)
os.makedirs(out, exist_ok=True)
g = np.load(os.path.join(FINN_DIR, "models", "golden_io.npz"))
np.save(os.path.join(out, "input.npy"), g["x"].astype(np.float32))
np.save(os.path.join(out, "expected.npy"), g["logits"].astype(np.float32))

steps = ["step_convert_to_hw", "step_create_dataflow_partition", "step_minimize_bit_width_datatype_only", "step_specialize_layers",
         "step_apply_folding_config", "step_minimize_bit_width", "step_set_fifo_depths", "step_generate_estimate_reports",
         "step_hw_codegen"]
if not dry:
    steps += ["step_hw_ipgen", "step_create_stitched_ip", "step_measure_rtlsim_performance", "step_out_of_context_synthesis"]
O, V = c.DataflowOutputType, c.VerificationStepType
cfg = c.DataflowBuildConfig(
    output_dir=out, synth_clk_period_ns=5.0, fpga_part=os.environ.get("FINN_PART", "xczu9eg-ffvb1156-2-e"), steps=steps,
    folding_config_file=os.path.join(FINN_DIR, "build", opt, "final_hw_config.json"), standalone_thresholds=True,
    auto_fifo_depths=False,              # the depths are in final_hw_config.json
    generate_outputs=[O.ESTIMATE_REPORTS] if dry else [O.ESTIMATE_REPORTS, O.STITCHED_IP, O.RTLSIM_PERFORMANCE, O.OOC_SYNTH],
    verify_steps=[] if dry else [V.FOLDED_HLS_CPPSIM, V.STITCHED_IP_RTLSIM],
    verify_input_npy=os.path.join(out, "input.npy"), verify_expected_output_npy=os.path.join(out, "expected.npy"))
sys.exit(build.build_dataflow_cfg(os.path.join(FINN_DIR, "models", "02_streamlined.onnx"), cfg))
