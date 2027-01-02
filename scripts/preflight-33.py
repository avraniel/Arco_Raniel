"""Check the staged package set, credentials and build-time ABI without executing payload code."""
from pathlib import Path
import re
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
repo = root / "packages/local-repo/x86_64"
image = root / "archiso/airootfs"
pins = root / "packages/manifests/phase3.3/local.sha256"


def output(*args):
    return subprocess.check_output(args, text=True)


def check(condition, message):
    if not condition:
        sys.exit(message)


expected = {line.split()[1] for line in pins.read_text().splitlines()}
check(expected == {p.name for p in repo.glob("*.pkg.tar.zst")}, "Local package set differs from lock")
subprocess.run(["sha256sum", "--check", pins], cwd=repo, check=True)
for path in repo.glob("*.pkg.tar.zst"):
    if path.name.startswith(("audio-converter-pro-", "wallpaper-cache-", "proconvert-studio-")):
        files = output("bsdtar", "-tf", path).splitlines()
        check(any(f.startswith("usr/share/applications/") and f.endswith(".desktop") for f in files),
              f"Missing desktop entry in {path.name}")
        for f in files:
            if f.endswith(".py"):
                compile(subprocess.check_output(["bsdtar", "-xOf", path, f]), f, "exec")

# Print only filenames, never matching values.
secret = re.compile(rb"-----BEGIN (?:[A-Z0-9 ]+ )?PRIVATE KEY-----|(?:gh[pousr]_|github_pat_)[a-zA-Z0-9_]{30,}|(?:AKIA|ASIA)[A-Z0-9]{16}|AIza[\w-]{35}|xox[baprs]-[\w-]{16,}|(?:https?|ssh)://[^/\s:@]+:[^/\s@]+@|/home/niel/")
scanned = 0
for folder in (image, root / "overlay", root / "packages/phase3"):
    for path in folder.rglob("*"):
        if path.is_symlink() or not path.is_file() or path.is_relative_to(image / "opt/arco-raniel/repo"):
            continue
        data = path.read_bytes()
        if b"\0" not in data:
            check(not secret.search(data), f"Review sensitive data in {path.relative_to(root)}")
            scanned += 1
print(f"Text scan passed for {scanned} files")

# Verify the libraries selected by the local Arch sync databases.
with tempfile.TemporaryDirectory() as work:
    package, = repo.glob("calamares-*.pkg.tar.zst")
    subprocess.run(["bsdtar", "-xf", package, "-C", work, "usr/lib/calamares/modules/partition"], check=True)
    module, = Path(work).glob("usr/lib/calamares/modules/partition/*.so")
    check("[libkpmcore.so.14]" in output("readelf", "-d", module), "Unexpected partition module ABI")
    for package, pattern in [("kpmcore", r"^usr/lib/libkpmcore\.so\.14$"),
                             ("linux-zen", r"^usr/lib/modules/[^/]+-zen/vmlinuz$")]:
        version = output("pacman", "-Sp", "--print-format", "%n %v", f"extra/{package}")
        version, = [line.split()[1] for line in version.splitlines() if line.startswith(package + " ")]
        archive = Path("/var/cache/pacman/pkg") / f"{package}-{version}-x86_64.pkg.tar.zst"
        if archive.exists():
            listing = output("bsdtar", "-tf", archive)
        else:
            listing = output("pacman", "-Flq", f"extra/{package}")
        check(re.search(pattern, listing, re.M), f"Unexpected layout for {package} {version}")
        print(package, version, "payload layout OK")
