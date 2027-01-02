"""Initialize empty Plasma image containments at login and after layout changes."""
from pathlib import Path
from gi.repository import Gio, GLib

SCRIPT = """
desktops().forEach(function (desktop) {
    if (desktop.wallpaperPlugin !== "org.kde.image") return;
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    if (desktop.readConfig("Image", "") || desktop.readConfig("ArcoInitialized", false)) return;
    desktop.writeConfig("Image", "file:///usr/share/wallpapers/ArcoRaniel/default.jpg");
    desktop.writeConfig("ArcoInitialized", true);
    print("Initialized desktop " + desktop.id);
});
"""
SERVICE = "org.kde.plasmashell"
pending = None


def initialize():
    global pending
    pending = None
    try:
        bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
        result = bus.call_sync(SERVICE, "/PlasmaShell", "org.kde.PlasmaShell",
                               "evaluateScript", GLib.Variant("(s)", (SCRIPT,)),
                               None, Gio.DBusCallFlags.NO_AUTO_START, 10000, None)
        if result.unpack()[0]:
            print(result.unpack()[0], flush=True)
    except GLib.Error as error:
        print(error, flush=True)
    return False


def schedule(*args):
    global pending
    if pending is None:
        pending = GLib.timeout_add(1500, initialize)


if __name__ == "__main__":
    # Watch the filename across KConfig atomic replacements, including hotplug.
    layout = Path(GLib.get_user_config_dir()) / "plasma-org.kde.plasma.desktop-appletsrc"
    monitor = Gio.File.new_for_path(str(layout)).monitor_file(Gio.FileMonitorFlags.NONE, None)
    monitor.connect("changed", schedule)
    Gio.bus_watch_name(Gio.BusType.SESSION, SERVICE, Gio.BusNameWatcherFlags.NONE, schedule, None)
    GLib.MainLoop().run()
