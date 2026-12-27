#!/usr/bin/env python3
"""One-shot KWin window list and activation helper for the sidebar pager preview."""
import json
import os
import sys
import tempfile

try:
    import gi
    gi.require_version('Gio', '2.0')
    from gi.repository import Gio, GLib
except ImportError:
    print('[]')
    sys.exit(1)

KWIN_SERVICE = 'org.kde.KWin'
SCRIPTING_PATH = '/Scripting'
SCRIPTING_IFACE = 'org.kde.kwin.Scripting'
CALLBACK_PATH = '/raniel/pager_windows'
CALLBACK_IFACE = 'local.RanielPagerWindows'
CALLBACK_XML = """<node><interface name="local.RanielPagerWindows">
<method name="Receive"><arg type="s" name="payload"/></method>
</interface></node>"""


def run_kwin_script(bus, script_body, plugin_name, wait_for_callback=False):
    owner = bus.call_sync('org.freedesktop.DBus', '/org/freedesktop/DBus',
                          'org.freedesktop.DBus', 'GetNameOwner',
                          GLib.Variant('(s)', (KWIN_SERVICE,)),
                          GLib.VariantType.new('(s)'),
                          Gio.DBusCallFlags.NO_AUTO_START, 1500, None).unpack()[0]
    info = None
    reg = None
    result = None
    loop = GLib.MainLoop()

    if wait_for_callback:
        info = Gio.DBusNodeInfo.new_for_xml(CALLBACK_XML)

        def on_call(_conn, sender, _path, _iface, method, args, invocation):
            nonlocal result
            if sender != owner:
                invocation.return_dbus_error(
                    'org.freedesktop.DBus.Error.AccessDenied', 'Unexpected sender')
                return
            invocation.return_value(None)
            if method == 'Receive':
                result = args.unpack()[0]
                loop.quit()

        reg = bus.register_object(CALLBACK_PATH, info.interfaces[0], on_call)

    with tempfile.NamedTemporaryFile(suffix='.js', mode='w', delete=False, encoding='utf-8') as f:
        f.write(script_body)
        script_path = f.name

    try:
        bus.call_sync(KWIN_SERVICE, SCRIPTING_PATH, SCRIPTING_IFACE, 'unloadScript',
                      GLib.Variant('(s)', (plugin_name,)), None,
                      Gio.DBusCallFlags.NO_AUTO_START, 1500, None)
        bus.call_sync(KWIN_SERVICE, SCRIPTING_PATH, SCRIPTING_IFACE, 'loadScript',
                      GLib.Variant('(ss)', (script_path, plugin_name)),
                      GLib.VariantType.new('(i)'),
                      Gio.DBusCallFlags.NO_AUTO_START, 1500, None)
        bus.call_sync(KWIN_SERVICE, SCRIPTING_PATH, SCRIPTING_IFACE, 'start',
                      None, None, Gio.DBusCallFlags.NO_AUTO_START, 1500, None)
        if wait_for_callback:
            GLib.timeout_add(1500, loop.quit)
            loop.run()
    finally:
        try:
            bus.call_sync(KWIN_SERVICE, SCRIPTING_PATH, SCRIPTING_IFACE, 'unloadScript',
                          GLib.Variant('(s)', (plugin_name,)), None,
                          Gio.DBusCallFlags.NO_AUTO_START, 1500, None)
        except GLib.Error:
            pass
        if reg is not None:
            bus.unregister_object(reg)
        try:
            os.unlink(script_path)
        except OSError:
            pass

    return result


def list_windows(bus):
    service = json.dumps(bus.get_unique_name())
    script = f"""
const out = [];
for (const w of workspace.windowList()) {{
    if (!w.normalWindow || w.skipTaskbar || w.specialWindow) continue;
    const desktops = w.onAllDesktops ? [] : Array.from(w.desktops).map(d => d.x11DesktopNumber);
    const area = (w.output && w.output.geometry) ? w.output.geometry : workspace.virtualScreenGeometry;
    const g = w.frameGeometry;
    let rect = null;
    if (area && g && area.width > 0 && area.height > 0) {{
        const rx = Math.max(0, Math.min(0.94, (g.x - area.x) / area.width));
        const ry = Math.max(0, Math.min(0.92, (g.y - area.y) / area.height));
        const rw = Math.max(0.06, Math.min(1 - rx, g.width / area.width));
        const rh = Math.max(0.08, Math.min(1 - ry, g.height / area.height));
        rect = {{ x: rx, y: ry, w: rw, h: rh }};
    }}
    out.push({{
        id: String(w.internalId),
        title: w.caption || "",
        cls: w.resourceClass || "",
        desktopFile: w.desktopFileName || "",
        desktops: desktops,
        allDesktops: !!w.onAllDesktops,
        active: !!w.active,
        minimized: !!w.minimized,
        rect: rect
    }});
}}
callDBus({service}, {json.dumps(CALLBACK_PATH)}, {json.dumps(CALLBACK_IFACE)}, "Receive", JSON.stringify(out));
"""
    payload = run_kwin_script(bus, script, 'raniel_pager_list', wait_for_callback=True)
    if not payload:
        return []
    return json.loads(payload)


def activate_window(bus, window_id):
    target = json.dumps(window_id)
    script = f"""
const target = {target};
for (const w of workspace.windowList()) {{
    if (String(w.internalId) !== target) continue;
    if (!w.onAllDesktops && w.desktops && w.desktops.length > 0) {{
        const cur = workspace.currentDesktop;
        const onCurrent = Array.from(w.desktops).some(d => d === cur);
        if (!onCurrent) workspace.currentDesktop = w.desktops[0];
    }}
    if (w.minimized) w.minimized = false;
    workspace.activeWindow = w;
    break;
}}
"""
    run_kwin_script(bus, script, 'raniel_pager_activate', wait_for_callback=False)


def main():
    action = sys.argv[1] if len(sys.argv) > 1 else 'list'
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    if action == 'list':
        print(json.dumps(list_windows(bus)), flush=True)
        return 0
    if action == 'activate' and len(sys.argv) > 2:
        activate_window(bus, sys.argv[2])
        return 0
    return 2


if __name__ == '__main__':
    try:
        sys.exit(main())
    except Exception:
        if len(sys.argv) <= 1 or sys.argv[1] == 'list':
            print('[]', flush=True)
        sys.exit(1)
