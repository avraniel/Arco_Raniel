#!/usr/bin/env bash
# Raniel Island v1.5.1 - KDE Plasma 6 Night Light control
# Uses the org.kde.KWin.NightLight interface exposed at
# /org/kde/KWin/NightLight.  Toggling is implemented with KWin's
# inhibit()/uninhibit(cookie) API so the user's Night Light schedule and
# temperature configuration are never overwritten.
set -u

cmd="${1:-status}"
SERVICE="org.kde.KWin"
PATH_NL="/org/kde/KWin/NightLight"
IFACE="org.kde.KWin.NightLight"
STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}/raniel-island"
COOKIE_FILE="$STATE_DIR/night-light-inhibit-cookie"

qdbus_bin=""
for q in qdbus6 qdbus; do
    if command -v "$q" >/dev/null 2>&1; then
        qdbus_bin="$q"
        break
    fi
done

prop() {
    [[ -n "$qdbus_bin" ]] || return 1
    "$qdbus_bin" "$SERVICE" "$PATH_NL" "$IFACE.$1" 2>/dev/null | tail -n 1
}

bool_value() {
    case "${1,,}" in
        true|1) echo true ;;
        false|0) echo false ;;
        *) return 1 ;;
    esac
}

available() {
    local v
    v="$(prop available || true)"
    [[ "$(bool_value "$v" 2>/dev/null || true)" == "true" ]]
}

status() {
    [[ -n "$qdbus_bin" ]] || { echo unavailable; return 0; }
    available || { echo unavailable; return 0; }

    local enabled inhibited
    enabled="$(bool_value "$(prop enabled || true)" 2>/dev/null || true)"
    inhibited="$(bool_value "$(prop inhibited || true)" 2>/dev/null || true)"

    # "On" means Night Light is configured/enabled and Raniel Island has not
    # inhibited it. KWin may still report running=false during daylight when
    # the user's schedule says no color shift is currently required.
    if [[ "$enabled" == "true" && "$inhibited" != "true" ]]; then
        echo on
    else
        echo off
    fi
}

do_inhibit() {
    mkdir -p "$STATE_DIR"
    chmod 700 "$STATE_DIR" 2>/dev/null || true
    local cookie
    cookie="$($qdbus_bin "$SERVICE" "$PATH_NL" "$IFACE.inhibit" 2>/dev/null | tail -n 1 | tr -dc '0-9')"
    if [[ -n "$cookie" ]]; then
        printf '%s\n' "$cookie" > "$COOKIE_FILE"
        chmod 600 "$COOKIE_FILE" 2>/dev/null || true
        return 0
    fi
    return 1
}

do_uninhibit() {
    [[ -r "$COOKIE_FILE" ]] || return 1
    local cookie
    cookie="$(tr -dc '0-9' < "$COOKIE_FILE")"
    [[ -n "$cookie" ]] || return 1
    if "$qdbus_bin" "$SERVICE" "$PATH_NL" "$IFACE.uninhibit" "$cookie" >/dev/null 2>&1; then
        rm -f "$COOKIE_FILE"
        return 0
    fi
    return 1
}

case "$cmd" in
    status)
        status
        ;;
    toggle)
        [[ -n "$qdbus_bin" ]] || { echo unavailable; exit 0; }
        available || { echo unavailable; exit 0; }

        inhibited="$(bool_value "$(prop inhibited || true)" 2>/dev/null || true)"
        enabled="$(bool_value "$(prop enabled || true)" 2>/dev/null || true)"

        if [[ "$inhibited" == "true" ]]; then
            # We can safely release only an inhibition created by this helper.
            if ! do_uninhibit; then
                # Another client owns the inhibition. Do not disturb it.
                echo off
                exit 0
            fi
        elif [[ "$enabled" == "true" ]]; then
            do_inhibit || true
        else
            # Night Light is disabled in KDE settings. The D-Bus API exposes
            # enabled as read-only, so do not rewrite kwinrc behind KDE's back.
            echo off
            exit 0
        fi

        sleep 0.12
        status
        ;;
    *)
        echo unavailable
        ;;
esac
