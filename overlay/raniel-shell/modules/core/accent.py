"""Choose a readable accent and harmonized palette from a local Plasma wallpaper. No network or writes."""
import colorsys
import json
import os
from pathlib import Path
import sys
import time
from urllib.parse import unquote, urlsplit

IMAGE_EXTENSIONS = {'.png', '.jpg', '.jpeg', '.webp', '.avif'}


def config_path():
    config = Path(os.getenv("XDG_CONFIG_HOME") or Path.home() / ".config")
    return config / "plasma-org.kde.plasma.desktop-appletsrc"


def resolve_image_path(raw_value):
    value = raw_value.strip()
    if not value:
        return None
    url = urlsplit(value)
    if url.scheme == "file" and not url.netloc:
        value = unquote(url.path)
    path = Path(value)
    if not path.is_absolute():
        return None
    if path.is_file():
        return path
    if path.is_dir():
        images_dir = path / "contents" / "images"
        if images_dir.is_dir():
            choices = sorted(
                p for p in images_dir.iterdir()
                if p.suffix.lower() in IMAGE_EXTENSIONS and p.is_file()
            )
            if choices:
                landscape = [
                    p for p in choices
                    if p.stem.split("x")[0].isdigit()
                    and p.stem.split("x")[-1].isdigit()
                    and int(p.stem.split("x")[0]) > int(p.stem.split("x")[-1])
                ]
                return (landscape or choices)[0]
    return None


def current_image():
    rc = config_path()
    section = False
    for line in rc.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith("["):
            section = line.endswith("[Wallpaper][org.kde.image][General]")
        elif section and line.startswith("Image="):
            resolved = resolve_image_path(line.split("=", 1)[1])
            if resolved is not None:
                return resolved
    raise ValueError("No static desktop image")


def hex_hls(hue, light, sat):
    h = hue % 1.0
    l = max(0.0, min(1.0, light))
    s = max(0.0, min(1.0, sat))
    rgb = colorsys.hls_to_rgb(h, l, s)
    return "#" + "".join(f"{round(c * 255):02x}" for c in rgb)


def dominant_hue_sat(path):
    from PIL import Image
    with Image.open(path) as source:
        source.thumbnail((96, 96))
        image = source.convert("RGB").quantize(colors=12).convert("RGB")
    candidates = []
    for count, rgb in image.getcolors():
        hue, light, sat = colorsys.rgb_to_hls(*(v / 255 for v in rgb))
        score = (count ** 0.6) * sat * min(light, 1 - light)
        if sat > 0.14 and 0.08 < light < 0.94:
            candidates.append((score, hue, sat))
    if not candidates:
        return None
    _, hue, sat = max(candidates)
    return hue, sat


def palette(path):
    picked = dominant_hue_sat(path)
    try:
        mtime = path.stat().st_mtime
    except OSError:
        mtime = 0.0
    if picked is None:
        return {
            "path": str(path),
            "mtime": mtime,
            "accent": "#dadade",
            "accentLight": "#55555e",
            "surface": "#111114",
            "card": "#1e1e23",
            "raised": "#2d2d34",
            "selected": "#3c3c46",
            "muted": "#c6c6ce",
            "warm": "#dfc4ae",
            "cool": "#b8c7dc",
            "ink": "#18181d",
            "surfaceLight": "#f3f3f5",
            "cardLight": "#ffffff",
            "raisedLight": "#e6e6eb",
            "selectedLight": "#d8d8e1",
            "mutedLight": "#62626c",
        }
    hue, sat = picked
    return {
        "path": str(path),
        "mtime": mtime,
        "accent": hex_hls(hue, 0.74, min(0.88, max(0.52, sat))),
        "accentLight": hex_hls(hue, 0.42, min(0.82, max(0.45, sat))),
        "surface": hex_hls(hue, 0.075, min(0.28, sat * 0.40)),
        "card": hex_hls(hue, 0.135, min(0.26, sat * 0.36)),
        "raised": hex_hls(hue, 0.205, min(0.30, sat * 0.42)),
        "selected": hex_hls(hue, 0.285, min(0.40, sat * 0.56)),
        "muted": hex_hls(hue, 0.81, min(0.26, sat * 0.36)),
        "warm": hex_hls(hue + 0.08, 0.78, min(0.72, max(0.45, sat * 0.8))),
        "cool": hex_hls(hue - 0.08, 0.74, min(0.72, max(0.45, sat * 0.8))),
        "ink": hex_hls(hue, 0.10, min(0.36, sat * 0.45)),
        "surfaceLight": hex_hls(hue, 0.95, min(0.24, sat * 0.30)),
        "cardLight": "#ffffff",
        "raisedLight": hex_hls(hue, 0.90, min(0.28, sat * 0.36)),
        "selectedLight": hex_hls(hue, 0.86, min(0.38, sat * 0.48)),
        "mutedLight": hex_hls(hue, 0.42, min(0.22, sat * 0.28)),
    }


def accent(path):
    return palette(path)["accent"]


def stat_sig(path):
    try:
        st = path.stat()
        return (st.st_mtime_ns, st.st_size)
    except OSError:
        return None


def watch():
    rc = config_path()
    last_sig = None
    while True:
        rc_sig = stat_sig(rc)
        try:
            path = current_image()
            img_sig = stat_sig(path)
        except (OSError, ValueError):
            path = None
            img_sig = None
        sig = (rc_sig, str(path) if path else "", img_sig)
        if sig != last_sig:
            last_sig = sig
            if path is not None:
                try:
                    print(json.dumps(palette(path)), flush=True)
                except Exception:
                    print(json.dumps({"error": "unreadable"}), flush=True)
            else:
                print(json.dumps({"error": "missing"}), flush=True)
        time.sleep(2.0)


if __name__ == "__main__":
    args = sys.argv[1:]
    if "--path" in args:
        try:
            print(str(current_image()), flush=True)
            sys.exit(0)
        except (OSError, ValueError):
            sys.exit(1)
    if "--watch" in args:
        try:
            watch()
        except KeyboardInterrupt:
            sys.exit(0)
    use_json = "--json" in args
    paths = [a for a in args if not a.startswith("--")]
    try:
        path = Path(paths[0]) if paths else current_image()
        if not path.is_file():
            raise ValueError("Not a file")
        if use_json:
            print(json.dumps(palette(path)), flush=True)
        else:
            print(accent(path), flush=True)
    except Exception:
        sys.exit(1)
