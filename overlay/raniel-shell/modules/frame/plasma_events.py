"""Read-only Plasma event bridge. Never own a notification service or log payloads."""
import configparser
from pathlib import Path
import json
import os
import sys

try:
    from gi.repository import Gio, GLib
except ImportError:
    sys.exit(1)

SERVICE = 'org.freedesktop.Notifications'
MANAGER = 'org.kde.NotificationManager'
DESKTOPS = 'org.kde.KWin.VirtualDesktopManager'
WATCHER = """<node><interface name="org.kde.NotificationWatcher">
<method name="Notify"><arg type="u"/><arg type="s"/><arg type="u"/><arg type="s"/>
<arg type="s"/><arg type="s"/><arg type="as"/><arg type="a{sv}"/><arg type="i"/></method>
<method name="CloseNotification"><arg type="u"/></method>
</interface></node>"""


def emit(**event):
    print(json.dumps(event), flush=True)


def notification(args):
    number, app, previous, _, title, _, _, hints, _ = args
    if hints.get('transient') or 'x-kde-user-action-feedback' in hints:
        return None
    return dict(kind='notice', number=number, previous=previous,
                app=app[:80], title=title[:200])


def native_popups_disabled(hints, config=None):
    """Only take over previews when Plasma has an explicit per-source opt-out."""
    desktop = hints.get('desktop-entry', '')
    service = hints.get('x-kde-appname', '')
    if not isinstance(desktop, str) or not isinstance(service, str):
        return False
    if desktop:
        group = 'Applications][' + desktop.removesuffix('.desktop')
    elif service:
        group = 'Services][' + service
    else:
        group = 'Applications][@other'
    if config is None:
        config = Path(os.getenv('XDG_CONFIG_HOME') or Path.home() / '.config') / 'plasmanotifyrc'
    settings = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        settings.read(config, encoding='utf-8')
        return not settings.getboolean(group, 'ShowPopups', fallback=True)
    except (configparser.Error, ValueError, OSError):
        return False


class Bridge:
    owner = None

    def __init__(self, bus):
        self.bus = bus
        bus.signal_subscribe('org.kde.KWin', DESKTOPS, None, '/VirtualDesktopManager',
                             None, Gio.DBusSignalFlags.NONE, self.changed)
        Gio.bus_watch_name_on_connection(bus, 'org.kde.KWin', Gio.BusNameWatcherFlags.NONE,
                                         self.desktops, lambda *_: emit(kind='fallback'))
        if os.getenv('RANIEL_NOTIFICATIONS') != '0' and '--no-notifications' not in sys.argv:
            self.info = Gio.DBusNodeInfo.new_for_xml(WATCHER)
            bus.register_object('/NotificationWatcher', self.info.interfaces[0], self.receive)
            Gio.bus_watch_name_on_connection(bus, SERVICE, Gio.BusNameWatcherFlags.NONE,
                                             self.register, self.lost)

    def call(self, service, path, interface, method, args=None):
        return self.bus.call_sync(service, path, interface, method, args, None,
                                  Gio.DBusCallFlags.NO_AUTO_START, 1500, None)

    def register(self, bus, name, owner):
        self.owner = owner
        try:
            self.call(owner, '/org/freedesktop/Notifications', MANAGER, 'RegisterWatcher')
            emit(kind='watch', available=True)
        except GLib.Error:
            self.lost()

    def lost(self, *_):
        self.owner = None
        emit(kind='watch', available=False)

    def can_preview(self):
        if os.getenv('RANIEL_AUTO_PREVIEW') == '0':
            return False
        try:
            inhibited, = self.call(self.owner, '/org/freedesktop/Notifications',
                                   'org.freedesktop.DBus.Properties', 'Get',
                                   GLib.Variant('(ss)', (SERVICE, 'Inhibited'))).unpack()
            return inhibited is False
        except GLib.Error:
            # Keep the history available, but respect an unknown DND state.
            return False

    def receive(self, bus, sender, path, interface, method, args, invocation):
        if sender != self.owner:
            invocation.return_dbus_error('org.freedesktop.DBus.Error.AccessDenied', 'Unexpected sender')
            return
        invocation.return_value(None)
        if method == 'Notify':
            values = args.unpack()
            item = notification(values)
            if item:
                emit(**item, preview=native_popups_disabled(values[7]) and self.can_preview())

    def changed(self, bus, sender, path, interface, name, args):
        if name in ('currentChanged', 'countChanged', 'desktopsChanged'):
            self.desktops()

    def desktops(self, *_):
        try:
            data, = self.call('org.kde.KWin', '/VirtualDesktopManager',
                              'org.freedesktop.DBus.Properties', 'GetAll',
                              GLib.Variant('(s)', (DESKTOPS,))).unpack()
            index = next(i for i, uid, _ in data['desktops'] if uid == data['current'])
            emit(kind='desktop', current=index + 1, count=data['count'])
        except (GLib.Error, KeyError, StopIteration):
            emit(kind='fallback')


if __name__ == '__main__':
    try:
        bridge = Bridge(Gio.bus_get_sync(Gio.BusType.SESSION, None))
        GLib.MainLoop().run()
    except GLib.Error:
        sys.exit(1)
