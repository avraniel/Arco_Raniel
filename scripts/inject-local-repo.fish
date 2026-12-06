#!/usr/bin/env fish
set -l ROOT (realpath (dirname (status filename))/..)
set -l PROFILE "$ROOT/archiso"
set -l REPO "$ROOT/packages/local-repo/x86_64"
set -l ISO_REPO "$PROFILE/airootfs/opt/arco-raniel/repo"

mkdir -p "$ISO_REPO"
rm -f "$ISO_REPO"/*
cp -a "$REPO"/*.pkg.tar.zst "$ISO_REPO/" 2>/dev/null
cp -a "$REPO"/arco-raniel.db* "$ISO_REPO/" 2>/dev/null
cp -a "$REPO"/arco-raniel.files* "$ISO_REPO/" 2>/dev/null

# Add local repo to the live environment pacman.conf, if not already present.
set -l LIVE_CONF "$PROFILE/airootfs/etc/pacman.conf"
if test -f "$LIVE_CONF"; and not grep -q '^\[arco-raniel\]' "$LIVE_CONF"
    printf '\n[arco-raniel]\nSigLevel = Optional TrustAll\nServer = file:///opt/arco-raniel/repo\n' >> "$LIVE_CONF"
end

echo "✓ Local repository payload injected into live filesystem."
echo "Note: build-time use of local packages is enabled by scripts/build-iso.fish"
