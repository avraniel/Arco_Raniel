#!/usr/bin/env fish
set -l ROOT (realpath (dirname (status filename))/..)
set -l PROFILE "$ROOT/archiso"

if not command -q mkarchiso
    echo "archiso is not installed. Install it first:"
    echo "  sudo pacman -S --needed archiso"
    exit 1
end

set -l RELENG /usr/share/archiso/configs/releng
if not test -d "$RELENG"
    echo "Cannot find $RELENG"
    exit 1
end

echo "Bootstrapping Arco_Raniel from the installed Archiso releng profile..."
set -l TMP (mktemp -d)
cp -a "$RELENG/." "$TMP/"

# Preserve our project-owned overlay while refreshing Archiso scaffolding.
for item in profiledef.sh pacman.conf packages.x86_64 efiboot grub syslinux
    if test -e "$TMP/$item"
        rm -rf "$PROFILE/$item"
        cp -a "$TMP/$item" "$PROFILE/$item"
    end
end
rm -rf "$TMP"

# Merge Arco_Raniel packages without duplicates.
cat "$ROOT/packages/manifests/arco-raniel-live-packages.txt" \
    | string match -rv '^\s*(#|$)' \
    >> "$PROFILE/packages.x86_64"

sort -u "$PROFILE/packages.x86_64" -o "$PROFILE/packages.x86_64"

# Branding identifiers in profiledef.sh.
sed -i \
    -e 's/^iso_name=.*/iso_name="arco_raniel-phase3.3"/' \
    -e 's/^iso_label=.*/iso_label="ARCO_RANIEL_3_3"/' \
    -e 's/^iso_publisher=.*/iso_publisher="Arco_Raniel"/' \
    -e 's/^iso_application=.*/iso_application="Arco_Raniel Phase 3.3 KDE (Linux Zen) Live ISO"/' \
    "$PROFILE/profiledef.sh"

echo "✓ Archiso releng profile bootstrapped."
echo "Next: fish scripts/sync-overlay.fish"
