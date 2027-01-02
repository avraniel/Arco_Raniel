"""Audit Arch ISO ELF dependencies without loading code or using host libraries."""
import os
from pathlib import Path
import re
import subprocess
import sys

root = Path(sys.argv[1]).resolve(strict=True)
lib = root / "usr/lib"
modules = list((lib / "calamares/modules").rglob("*.so"))
if not any(p.parent.name == "partition" for p in modules):
    sys.exit("Missing Calamares partition module")
pending = [root / "usr/bin/calamares", *modules, *lib.glob("libcalamares*.so.*")]
seen = set()
missing = set()
needed = set()
while pending:
    obj = pending.pop().resolve(strict=True)
    if not obj.is_relative_to(root):
        sys.exit(f"Library escapes ISO root: {obj}")
    if obj in seen:
        continue
    seen.add(obj)
    info = subprocess.check_output(
        ["readelf", "-dW", obj], text=True, env=dict(os.environ, LC_ALL="C")
    )
    search = []
    for paths in re.findall(r"\((?:RUNPATH|RPATH)\).*?\[([^]]+)\]", info):
        for entry in paths.split(":"):
            if entry.startswith("/"):
                search.append(root / entry.lstrip("/"))
            elif entry.startswith("$ORIGIN/"):
                search.append(obj.parent / entry.removeprefix("$ORIGIN/"))
    search.append(lib)
    for name in re.findall(r"\(NEEDED\).*?\[([^]]+)\]", info):
        needed.add(name)
        dep = next((d / name for d in search if (d / name).is_file()), None)
        if dep:
            pending.append(dep)
        else:
            missing.add(f"{obj.name} needs {name}")
if missing:
    sys.exit("\n".join(sorted(missing)))
if "libkpmcore.so.14" not in needed:
    sys.exit("Expected Calamares to link against libkpmcore.so.14")
print(f"Calamares and {len(modules)} modules passed ELF checks ({len(seen)} objects).")
