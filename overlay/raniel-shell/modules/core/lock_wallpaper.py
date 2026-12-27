"""Follow Plasma's primary desktop wallpaper using KDE's own lock screen."""
import json
import os
from pathlib import Path
import re
import tempfile
import subprocess
import sys
import time

from accent import config_path, resolve_image_path, stat_sig


VIDEO_PLUGIN = "org.raniel.lockvideo"
VIDEO_TYPES = {".mp4", ".mkv", ".webm", ".mov", ".m4v", ".avi"}


def skwd_path(screen, output):
    try:
        entries = json.loads(screen.get("Assignments") or "{}")
        entry = entries.get(output) or next(iter(entries.values()), {})
        assignment = entry.get("assignment") or json.loads(screen.get("Assignment") or "{}")
        source = assignment.get("source", {})
        return source.get("path") or entry.get("wallpaper", {}).get("path", "")
    except (AttributeError, ValueError):
        return ""


def desktop_image(output=""):
    screens = {}
    section = None
    for line in config_path().read_text(encoding="utf-8").splitlines():
        if line.startswith("["):
            section = re.fullmatch(r"\[Containments\]\[(\d+)\](?:\[Wallpaper\]\[(org\.kde\.image|org\.skwd\.wall\.plasma)\]\[General\])?", line)
        elif line.startswith(("lastScreen=", "wallpaperplugin=", "Image=", "Assignments=", "Assignment=")) and section:
            key, value = line.split("=", 1)
            if ((not section[2] and key in ("lastScreen", "wallpaperplugin"))
                    or (section[2] == "org.kde.image" and key == "Image")
                    or (section[2] == "org.skwd.wall.plasma" and key in ("Assignments", "Assignment"))):
                screens.setdefault(section[1], {})[key] = value
    for screen in screens.values():
        if screen.get("lastScreen") != "0":
            continue
        plugin = screen.get("wallpaperplugin", "org.kde.image")
        if plugin == "org.skwd.wall.plasma":
            raw = skwd_path(screen, output)
        elif plugin == "org.kde.image":
            raw = screen.get("Image", "")
        else:
            continue
        path = resolve_image_path(raw) if isinstance(raw, str) else None
        if path:
            return path
    return None


def poster(video, data):
    folder = data / "raniel-shell" / "lock-preview"
    folder.mkdir(mode=0o700, parents=True, exist_ok=True)
    target = folder / "frame.jpg"
    with tempfile.TemporaryDirectory(dir=folder) as temp:
        frame = Path(temp) / "preview.jpg"
        subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-y",
                        "-protocol_whitelist", "file", "-i", str(video), "-an",
                        "-frames:v", "1", "-vf", "scale=min(1920\\,iw):-2",
                        "-q:v", "3", str(frame)], timeout=15, check=True)
        if not frame.stat().st_size:
            raise ValueError("Empty preview")
        frame.chmod(0o600)
        frame.replace(target)
    return target.as_uri()


def sync(mode, path):
    if not path:
        return "No supported wallpaper"
    plugin = "org.kde.image"
    status = "Following desktop"
    image = path.as_uri()
    if path.suffix.lower() in VIDEO_TYPES:
        data = Path(os.getenv("XDG_DATA_HOME") or Path.home() / ".local/share")
        image = poster(path, data)
        status = "Static preview"
        if mode != "static":
            package = data / "plasma/wallpapers" / VIDEO_PLUGIN
            if not package.exists():
                try:
                    subprocess.run(["kpackagetool6", "-t", "Plasma/Wallpaper", "-i",
                                    str(Path(__file__).with_name(VIDEO_PLUGIN))],
                                   stdout=subprocess.DEVNULL, check=True, timeout=10)
                except (OSError, subprocess.SubprocessError):
                    pass
            if (package / "contents/ui/main.qml").is_file():
                plugin = VIDEO_PLUGIN
                status = "Video + preview"

    greeter = ["--file", "kscreenlockerrc", "--group", "Greeter"]
    def read(args):
        return subprocess.check_output(["kreadconfig6", *args], text=True, timeout=4).strip()

    def write(key, value, default=""):
        if read(key + ["--default", default]) != value:
            subprocess.run(["kwriteconfig6", "--notify", *key, value], check=True, timeout=4)

    def wallpaper_key(name, setting):
        return greeter + ["--group", "Wallpaper", "--group", name,
                          "--group", "General", "--key", setting]

    write(wallpaper_key("org.kde.image", "Image"), image)
    if plugin == VIDEO_PLUGIN:
        write(wallpaper_key(plugin, "PosterUrl"), image)
        write(wallpaper_key(plugin, "VideoUrl"), path.as_uri())
    write(greeter + ["--key", "WallpaperPlugin"], plugin, "org.kde.image")
    return status


def watch(mode, output):
    previous = None
    applied = None
    while True:
        signature = stat_sig(config_path())
        if signature != previous or previous is None:
            try:
                source = desktop_image(output)
                identity = (source, stat_sig(source)) if source else None
                if not identity or identity != applied:
                    status = sync(mode, source)
                    applied = identity
                previous = signature if status != "No supported wallpaper" else None
            except (OSError, ValueError, subprocess.SubprocessError):
                status = "Sync unavailable"
                previous = None
            print(status, flush=True)
        time.sleep(2 if previous else 10)


if __name__ == "__main__":
    if sys.argv[1:2] == ["--watch"]:
        watch(sys.argv[2] if len(sys.argv) > 2 else "auto",
              sys.argv[3] if len(sys.argv) > 3 else "")
    else:
        print(desktop_image() or "No static desktop image")
