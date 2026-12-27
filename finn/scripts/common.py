"""Shared helpers: locate the inputs, read the golden vectors, run the integer reference."""
import os
import sys

import numpy as np

HANDOFF = os.environ.get("PHASE2_DIR", "/work/Milestone1_Modified32x32/phase2")   # read only
OUT = os.environ.get("FINN_OUT", "/work/finn")
PART = "xczu9eg-ffvb1156-2-e"
sys.path.insert(0, HANDOFF)
sys.dont_write_bytecode = True
from int_ref import IntRef, read_mem  # noqa: E402

EXPORT = os.path.join(HANDOFF, "export")


def golden_images():
    g = os.path.join(EXPORT, "golden")
    return [os.path.join(g, d) for d in sorted(os.listdir(g)) if os.path.isdir(os.path.join(g, d))]


def golden(img_dir, name, digits, signed, shape):
    return read_mem(os.path.join(img_dir, f"{name}.mem"), digits, signed).reshape(shape)


def int_ref():
    return IntRef(EXPORT)
