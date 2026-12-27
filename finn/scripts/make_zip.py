"""Step 9: finn_for_vivado.zip = everything the person with Vivado needs. Run with any Python: python scripts/make_zip.py"""
import os
import zipfile

here = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
if os.name == "nt":
    here = "\\\\?\\" + here         # Windows: allow paths longer than 260 characters
keep = ["README.md", "folding", "vivado"] + [f"build/{o}/{d}" for o in ("match", "half", "quarter")
                                              for d in ("src", "report", "final_hw_config.json")]
dst = os.path.join(here, "finn_for_vivado.zip")
n = 0
with zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED) as z:
    for k in keep:
        p = os.path.join(here, *k.split("/"))
        files = [p] if os.path.isfile(p) else [os.path.join(r, f) for r, _, fs in os.walk(p) for f in fs]
        assert files, k
        for f in sorted(files):
            z.write(f, os.path.relpath(f, here).replace("\\", "/"))
            n += 1
print(n, "files,", os.path.getsize(dst) // 1024, "KB")
