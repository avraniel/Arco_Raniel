"""Index local images without starting Plasma or changing desktop settings."""
import json
import os
from pathlib import Path
import subprocess
import sys

extensions = {'.png', '.jpg', '.jpeg', '.webp', '.avif'}


def images(folder):
    try:
        return sorted(p for p in folder.iterdir() if p.suffix.lower() in extensions and p.is_file())
    except OSError:
        return []


def item(path, name):
    return dict(name=name, path=str(path), preview=path.as_uri())


def index(extra_folders=()):
    try:
        pictures = Path(subprocess.check_output(['xdg-user-dir', 'PICTURES'], text=True).strip())
    except (OSError, subprocess.SubprocessError):
        pictures = Path.home() / 'Pictures'
    data = Path(os.getenv('XDG_DATA_HOME') or Path.home() / '.local/share')
    for folder in dict.fromkeys([pictures / 'Wallpapers', data / 'wallpapers', Path('/usr/share/wallpapers'), *map(Path, extra_folders)]):
        for path in images(folder):
            yield item(path, path.stem)
        try:
            packages = sorted(folder.iterdir())
        except OSError:
            continue
        for package in packages:
            choices = images(package / 'contents/images') if package.is_dir() else []
            if choices:
                # Prefer landscape variants for the desktop preview and application.
                landscape = [p for p in choices if p.stem.split('x')[0].isdigit()
                             and p.stem.split('x')[-1].isdigit()
                             and int(p.stem.split('x')[0]) > int(p.stem.split('x')[-1])]
                yield item((landscape or choices)[0], package.name)


if __name__ == '__main__':
    print(json.dumps(list(index(sys.argv[1:]))))
