#!/usr/bin/env fish
set -l ROOT (realpath (dirname (status filename))/..)
set -l SKEL "$ROOT/archiso/airootfs/etc/skel"

mkdir -p "$SKEL/.config" "$SKEL/.local/share"; or exit 1

echo "Syncing portable KDE defaults..."
rsync -a --delete "$ROOT/overlay/kde-defaults/.config/" "$SKEL/.config/"; or exit 1
if test -d "$ROOT/overlay/kde-defaults/.local/share"
    rsync -a "$ROOT/overlay/kde-defaults/.local/share/" "$SKEL/.local/share/"; or exit 1
end

echo "Applying Phase 1C visual assets as the newest visual layer..."
if test -d "$ROOT/overlay/phase1c-visuals/local-share"
    rsync -a "$ROOT/overlay/phase1c-visuals/local-share/" "$SKEL/.local/share/"; or exit 1
end

# Phase 1C visual config overrides corresponding Phase 1B defaults where safe.
for f in kdeglobals plasmashellrc plasmarc
    if test -f "$ROOT/overlay/phase1c-visuals/$f"
        cp -a "$ROOT/overlay/phase1c-visuals/$f" "$SKEL/.config/$f"; or exit 1
    end
end

echo "Syncing Raniel Shell..."
mkdir -p "$SKEL/.config/quickshell"; or exit 1
rm -rf "$SKEL/.config/quickshell/dynamic-island" "$SKEL/.config/quickshell/raniel-shell"; or exit 1
cp -a "$ROOT/overlay/raniel-shell" "$SKEL/.config/quickshell/"; or exit 1

# Keep portable desktop configuration and discard machine-specific state.
rm -rf \
    "$SKEL/.config/kwinoutputconfig.json" \
    "$SKEL/.config/kscreen" \
    "$SKEL/.local/share/kscreen" \
    "$SKEL/.config/NetworkManager" \
    "$SKEL/.config/bluetooth" \
    "$SKEL/.local/share/kwalletd"; or exit 1

mkdir -p "$SKEL/.config/autostart"; or exit 1
rm -f "$SKEL/.config/autostart/raniel-island.desktop"; or exit 1
printf '%s\n' \
    '[Desktop Entry]' \
    'Type=Application' \
    'Name=Raniel Shell' \
    'Comment=Start Raniel Shell' \
    'OnlyShowIn=KDE;' \
    'Exec=sh -c "exec quickshell -n -p ~/.config/quickshell/raniel-shell/shell.qml"' \
    'Terminal=false' \
    'X-KDE-autostart-after=panel' \
    'X-KDE-StartupNotify=false' > "$SKEL/.config/autostart/raniel-shell.desktop"; or exit 1
chmod 644 "$SKEL/.config/autostart/raniel-shell.desktop"; or exit 1

find "$SKEL" -type f -name '*.nmconnection' -delete; or exit 1
echo "✓ Overlay synchronized."
