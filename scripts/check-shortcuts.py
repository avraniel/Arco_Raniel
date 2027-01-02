"""Audit the shipped shortcuts. Use --guest only inside a logged-in QA VM."""
from collections import defaultdict
from pathlib import Path
import sys

keys = defaultdict(list)
guest = sys.argv[1:] == ["--guest"]
root = Path(__file__).resolve().parents[1]
source = root / "overlay/kde-defaults/.config/kglobalshortcutsrc"
staged = root / "archiso/airootfs/etc/skel/.config/kglobalshortcutsrc"
if guest:
    from gi.repository import Gio, GLib
    from PySide6.QtGui import QKeySequence
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    source = Path("/etc/skel/.config/kglobalshortcutsrc")
elif source.read_bytes() != staged.read_bytes():
    sys.exit("Staged shortcuts differ from the overlay")

bindings = []
for line in source.read_text().splitlines():
    if line.startswith("["):
        component = line
    elif "=" in line and not line.startswith("_k_"):
        action, value = line.split("=", 1)
        # KConfig escapes the comma and backslash keys inside the shortcut list.
        field = value.replace(r"\\,,", "COMMA,")
        field = field.split(",")[0].replace("COMMA", ",").replace("\\\\\\\\", "\\")
        for key in field.split(r"\t"):
            if key and key != "none":
                keys[tuple(sorted(key.split("+")))].append(component + action)
                bindings.append((key, component.split("[")[-1][:-1], action))
for key, owner in {"Meta+V": "[plasmashell]show-on-mouse-pos", "Meta+L": "[ksmserver]Lock Session", "Meta+D": "[kwin]Show Desktop",
                   "Meta+A": "[plasmashell]switch to next activity",
                   "Meta+Shift+A": "[plasmashell]switch to previous activity",
                   "Meta+T": "[kwin]Edit Tiles", "Meta+Alt+Shift+L": "[kwin]KrohnkiteFocusRight",
                   "Meta+Alt+Shift+D": "[kwin]KrohnkiteDecrease",
                   "Meta+Ctrl+Shift+T": "[kwin]KrohnkiteTileLayout"}.items():
    if keys[tuple(sorted(key.split("+")))] != [owner]:
        sys.exit(f"{key} must belong exclusively to {owner}")
if keys.get(("Ctrl", "Meta", "Space")):
    sys.exit("Raniel launcher conflict")
duplicates = {key: owners for key, owners in keys.items() if len(owners) > 1}
if duplicates:
    sys.exit(str(duplicates))
print(len(keys), "unique bindings")
if guest:
    for key, component, action in bindings + [("Meta+Ctrl+Space", "raniel-shell", "toggle-application-launcher")]:
        sequence = QKeySequence.fromString(key)
        code = sequence[0].toCombined() if sequence.count() else 0
        owner = bus.call_sync("org.kde.kglobalaccel", "/kglobalaccel", "org.kde.KGlobalAccel",
                              "action", GLib.Variant("(i)", (code,)), None,
                              Gio.DBusCallFlags.NONE, 15000, None).unpack()[0][:2]
        status = "OK" if owner == [component, action] else "CHECK" if owner else "INACTIVE"
        print(status, key, component, action, "=>", *owner, flush=True)
