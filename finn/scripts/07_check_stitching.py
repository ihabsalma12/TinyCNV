"""Step 7: check that finn_design_wrapper.sv connects the layers exactly like FINN's own make_project.tcl."""
import os
import re
import sys

from common import OUT

for opt in sys.argv[1:]:
    src = os.path.join(OUT, "build", opt, "src")
    tcl = open(os.path.join(src, "finn_stitch", "make_project_original.tcl")).read()
    sv = open(os.path.join(src, "rtl", "finn_design_wrapper.sv")).read()
    # stream links in the Tcl: [get_bd_intf_pins A/out0_V] [get_bd_intf_pins B/in0_V]
    a = set()
    for l in tcl.splitlines():
        if l.startswith("connect_bd_intf_net"):
            p = re.findall(r"get_bd_intf_pins\s+/?([\w/]+)/(\w+)", l)
            if len(p) == 2:
                (x, xp), (y, yp) = p
                if xp.startswith("in"):
                    (x, xp), (y, yp) = (y, yp), (x, xp)
                # FINN wraps each MVAU in a sub-block: skip the link from the sub-block's own pin to the same pin inside
                if xp == yp and {x, y} == {x.split("/")[0], x.split("/")[0] + "/" + x.split("/")[0]}:
                    continue
                a.add((x.split("/")[-1], xp, y.split("/")[-1], yp))
    drv, snk = {}, {}
    for mod, inst, body in re.findall(r"^  (\w+) (\w+) \(\n(.*?)\n  \);", sv, re.S | re.M):
        for port, net in re.findall(r"\.(\w+)_(?:TDATA|tdata)\((\w+)_tdata\)", body):
            (drv if port.startswith(("out", "m_axis")) else snk)[net] = (inst, port)
    b = {(*drv[n], *snk[n]) for n in drv if n in snk}
    print(opt, "links in FINN's Tcl:", len(a), "links in the SystemVerilog top:", len(b), "SAME" if a == b else "DIFFERENT")
    if a != b:
        print(" only in Tcl:", sorted(a - b)[:8], "\n only in top:", sorted(b - a)[:8])
