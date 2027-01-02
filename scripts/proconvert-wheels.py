"""Stage pinned pure-Python modules beside the ProConvert entry point."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from urllib.request import urlopen
from zipfile import ZipFile

root = Path(__file__).resolve().parents[1]
cache = root / "work/wheels"
cache.mkdir(parents=True, exist_ok=True)
target = root / "archiso/airootfs/usr/share/proconvert-studio"
manifest = root / "packages/manifests/phase3.3/wheels.sha256"


def fetch(url):
    with urlopen(url, timeout=30) as response:
        return response.read()


def prepare(dest):
    for line in manifest.read_text().splitlines():
        digest, name = line.split()
        project, version, *_ = name.split("-")
        wheel = cache / name
        if not wheel.exists():
            meta = json.loads(fetch(f"https://pypi.org/pypi/{project}/{version}/json"))
            item, = [f for f in meta["urls"] if f["filename"] == name]
            if not item["url"].startswith("https://files.pythonhosted.org/"):
                sys.exit("Unexpected wheel origin")
            data = fetch(item["url"])
            if hashlib.sha256(data).hexdigest() != digest:
                sys.exit(f"Download hash mismatch for {name}")
            wheel.write_bytes(data)
        if hashlib.sha256(wheel.read_bytes()).hexdigest() != digest:
            sys.exit(f"Cache hash mismatch for {name}")
        with ZipFile(wheel) as archive:
            for member in archive.namelist():
                path = Path(member)
                if path.is_absolute() or ".." in path.parts or path.parts[0].endswith(".data"):
                    sys.exit(f"Unexpected wheel path {member}")
                if member.endswith("/"):
                    continue
                out = dest / path
                out.parent.mkdir(parents=True, exist_ok=True)
                with out.open("xb") as stream:
                    stream.write(archive.read(member))
                if out.suffix == ".py":
                    compile(out.read_bytes(), member, "exec")
    for module in ("pdf2docx", "pptx", "deep_translator", "pdf2image"):
        if not (dest / module / "__init__.py").is_file():
            sys.exit(f"Missing wheel module {module}")


def inventory(directory):
    if directory.is_symlink():
        sys.exit(f"Unexpected symlink {directory}")
    files = {}
    for path in directory.rglob("*"):
        if path.is_symlink():
            sys.exit(f"Unexpected symlink {path}")
        if path.is_file():
            files[path.relative_to(directory)] = hashlib.sha256(path.read_bytes()).digest()
    return files


try:
    with tempfile.TemporaryDirectory(dir=cache) as tmp:
        staged = Path(tmp) / "modules"
        prepare(staged)
        if len(sys.argv) > 1:
            # The installed directory also contains the application itself.
            target = Path(sys.argv[1])
            repo = root / "packages/local-repo/x86_64"
            package, = repo.glob("proconvert-studio-*.pkg.tar.zst")
            subprocess.run(["bsdtar", "-xkf", package, "-C", staged,
                            "--strip-components", "3", "usr/share/proconvert-studio/"],
                           check=True)
        elif not target.exists():
            staged.rename(target)
        if staged.exists() and inventory(staged) != inventory(target):
            sys.exit(f"Unexpected ProConvert files in {target}")
except OSError as error:
    sys.exit(f"ProConvert dependency preparation failed: {error}")
print("Verified all four pinned ProConvert wheels")
