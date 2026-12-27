#!/usr/bin/env python3
"""Register Raniel Launcher's Ctrl+Meta+Space action with KDE KGlobalAccel."""
import json
import sys

import gi
gi.require_version('Gio', '2.0')
from gi.repository import Gio, GLib

SERVICE = 'org.kde.kglobalaccel'
PATH = '/kglobalaccel'
IFACE = 'org.kde.KGlobalAccel'
COMPONENT = 'raniel-shell'
ACTION = 'toggle-application-launcher'
ACTION_ID = [COMPONENT, ACTION, 'Raniel Shell', 'Toggle Application Launcher']
KEY = 0x14000020  # Qt::CTRL | Qt::META | Qt::Key_Space
SHORTCUT = 'Ctrl+Meta+Space'
SET_PRESENT = 2
NO_AUTOLOADING = 4
IS_DEFAULT = 8


def emit(status, **extra):
    print(json.dumps({'status': status, **extra}), flush=True)


def call(bus, method, parameters, reply):
    result = bus.call_sync(SERVICE, PATH, IFACE, method, parameters, reply,
                           Gio.DBusCallFlags.NONE, 5000, None)
    return result


def shortcut_available(bus):
    # Plasma/KGlobalAccel builds expose either the newer QKeySequence method
    # or the older combined-int equivalent.
    try:
        result = call(bus, 'globalShortcutAvailable',
                      GLib.Variant('((ai)s)', (([KEY],), COMPONENT)),
                      GLib.VariantType.new('(b)'))
    except GLib.Error as error:
        if 'UnknownMethod' not in str(error) and 'Unknown method' not in str(error):
            raise
        result = call(bus, 'isGlobalShortcutAvailable',
                      GLib.Variant('(is)', (KEY, COMPONENT)),
                      GLib.VariantType.new('(b)'))
    return result.get_child_value(0).get_boolean()


def owns_requested_key(sequences):
    # Some KGlobalAccel builds serialize QKeySequence as a four-slot array,
    # padding unused chord slots with zeroes; others omit that padding.
    for sequence in sequences:
        if not sequence:
            continue
        chord = sequence[0]
        if chord and chord[0] == KEY and all(key == 0 for key in chord[1:]):
            return True
    return False


def main():
    global COMPONENT, ACTION, ACTION_ID
    hub = sys.argv[1:] == ["--hub"]
    if hub:
        COMPONENT = "raniel-productivity"
        ACTION = "toggle-productivity-hub"
        ACTION_ID = [COMPONENT, ACTION, "Raniel Productivity", "Toggle Productivity Hub"]
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    keys = [([KEY],)]
    # Register first so KGlobalAccel loads this action's persisted keys before
    # we decide whether the chord is already ours or belongs to another action.
    call(bus, 'doRegister', GLib.Variant('(as)', (ACTION_ID,)), GLib.VariantType.new('()'))
    # If Raniel already owns this binding, availability checks can report it
    # as occupied. Recognize our own saved binding before checking for others.
    current = call(bus, 'shortcutKeys', GLib.Variant('(as)', (ACTION_ID,)),
                   GLib.VariantType.new('(a(ai))')).get_child_value(0).unpack()
    if hub:
        # Activate only KDE's user-assigned keys. Never set a default or force a chord.
        call(bus, 'setShortcutKeys',
             GLib.Variant('(asa(ai)u)', (ACTION_ID, current, SET_PRESENT)),
             GLib.VariantType.new('(a(ai))'))
    elif owns_requested_key(current):
        # Ensure the persisted action is marked present so KGlobalAccel actually
        # activates and grabs the binding on subsequent startups.
        active = call(bus, 'setShortcutKeys',
                      GLib.Variant('(asa(ai)u)', (ACTION_ID, keys, SET_PRESENT)),
                      GLib.VariantType.new('(a(ai))')).get_child_value(0).unpack()
        if not owns_requested_key(active):
            emit('conflict', shortcut=SHORTCUT, current=active,
                 detail='KDE did not activate this binding; the key may be in use.')
            return 0
    else:
        # Leave other KDE actions intact. Do not steal a key assigned to a
        # different KDE action.
        if not shortcut_available(bus):
            emit('conflict', shortcut=SHORTCUT, current=current,
                 detail='KDE reports this chord is assigned to another action.')
            return 0

        active = call(bus, 'setShortcutKeys',
                      GLib.Variant('(asa(ai)u)', (ACTION_ID, keys, SET_PRESENT | NO_AUTOLOADING)),
                      GLib.VariantType.new('(a(ai))')).get_child_value(0).unpack()
        if not owns_requested_key(active):
            emit('conflict', shortcut=SHORTCUT, current=active,
                 detail='KDE did not activate this binding; the key may be in use.')
            return 0
        call(bus, 'setShortcutKeys',
             GLib.Variant('(asa(ai)u)', (ACTION_ID, keys, IS_DEFAULT)),
             GLib.VariantType.new('(a(ai))'))
    path_result = call(bus, 'getComponent', GLib.Variant('(s)', (COMPONENT,)),
                       GLib.VariantType.new('(o)'))
    component_path = path_result.get_child_value(0).get_string()
    is_active = bus.call_sync(SERVICE, component_path, 'org.kde.kglobalaccel.Component',
                              'isActive', None, GLib.VariantType.new('(b)'),
                              Gio.DBusCallFlags.NONE, 5000, None).get_child_value(0).get_boolean()
    if not is_active:
        emit('unavailable',
             detail='KDE registered the shortcut component but reports it is inactive.')
        return 1
    last_press_us = 0

    def emit_pressed_once():
        nonlocal last_press_us
        now = GLib.get_monotonic_time()
        # Some KGlobalAccel versions emit both the modern and compatibility
        # signals for one key event. Treat those as one launcher toggle.
        if now - last_press_us < 180_000:
            return
        last_press_us = now
        emit('pressed')

    def pressed(_connection, _sender, _path, _interface, _signal, parameters, _data):
        action, _options = parameters.unpack()
        if action == ACTION:
            emit_pressed_once()

    def legacy_pressed(_connection, _sender, _path, _interface, _signal, parameters, _data):
        component, action, _timestamp = parameters.unpack()
        if component == COMPONENT and action == ACTION:
            emit_pressed_once()

    # KGlobalAccel versions send either the newer component-local pressed
    # signal or the legacy globalShortcutPressed signal.
    bus.signal_subscribe(SERVICE, 'org.kde.kglobalaccel.Component',
                         'pressed', component_path, None,
                         Gio.DBusSignalFlags.NONE, pressed, None)
    bus.signal_subscribe(SERVICE, 'org.kde.kglobalaccel.Component',
                         'globalShortcutPressed', component_path, None,
                         Gio.DBusSignalFlags.NONE, legacy_pressed, None)
    emit('ready', shortcut=SHORTCUT)
    loop = GLib.MainLoop()
    try:
        loop.run()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except Exception as error:
        emit('unavailable', detail=str(error))
        sys.exit(1)
