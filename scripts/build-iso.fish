#!/usr/bin/env fish
set -l ROOT (realpath (dirname (status filename))/..)
set -l PROFILE "$ROOT/archiso"
set -l OUT "$ROOT/out"
set -l REPO "$ROOT/packages/local-repo/x86_64"

# The Bash entrypoint creates a unique output directory to avoid overwriting ISOs.
if set -q ARCO_ISO_OUTPUT_DIR
    set -l override (realpath -e -- "$ARCO_ISO_OUTPUT_DIR"); or exit 1
    if not test -d "$override"; or not test (dirname -- "$override") = "$ROOT/out"; or not string match -q 'build.*' (basename -- "$override")
        echo "Invalid wrapper output directory" >&2
        exit 1
    end
    set OUT "$override"
end

if not command -q mkarchiso
    echo "Missing mkarchiso. Install it with: sudo pacman -S --needed archiso"
    exit 1
end
if not test -f "$PROFILE/profiledef.sh"
    echo "Archiso profile is not bootstrapped."
    exit 1
end
# Required personal-build packages must be reviewed and staged first.
# Do not silently drop requested applications or download unreviewed binaries.
for pkg in google-chrome visual-studio-code-bin wallpaper-cache audio-converter-pro proconvert-studio
    set -l archives "$REPO/$pkg-"*.pkg.tar.zst
    set -l matches 0
    for archive in $archives
        set -l info (pacman -Qp "$archive" 2>/dev/null | string split ' ')
        if test (count $info) -ge 2; and test "$info[1]" = "$pkg"
            set matches (math $matches + 1)
        end
    end
    if test $matches -ne 1
        echo "Expected exactly one reviewed local package for $pkg in $REPO. See docs/PHASE3-FIXED-APPS.md." >&2
        exit 1
    end
end
if not sudo -v
    echo "mkarchiso requires working sudo on the Arch build machine." >&2
    exit 1
end

fish "$ROOT/scripts/build-local-repo.fish"; or exit 1
if not test -f "$REPO/arco-raniel.db"
    echo "Local repository database is missing. Add the required packages to $REPO." >&2
    exit 1
end
fish "$ROOT/scripts/sync-overlay.fish"; or exit 1
fish "$ROOT/scripts/inject-local-repo.fish"; or exit 1
fish "$ROOT/scripts/validate.fish"; or exit 1

mkdir -p "$OUT" "$ROOT/work"; or exit 1
# Failed builds can leave mounts in their work directories. Use a fresh directory.
set -l WORK (mktemp -d "$ROOT/work/phase3.1.XXXXXXXX"); or exit 1
set -l BUILD_CONF (mktemp "$ROOT/work/pacman.XXXXXXXX"); or exit 1
begin
    printf '%s\n' '[arco-raniel]' 'SigLevel = Optional TrustAll' "Server = file://$REPO" ''
    cat "$PROFILE/pacman.conf"
end > "$BUILD_CONF"; or exit 1

echo "Build-time local repository: $REPO"
echo "Building Arco_Raniel ISO..."
set -l BUILD_LOG "$WORK.log"
# Keep chroot mounts from propagating into the host namespace.
sudo unshare --mount --propagation private -- mkarchiso -v -C "$BUILD_CONF" -w "$WORK" -o "$OUT" "$PROFILE" 2>&1 | tee "$BUILD_LOG"
set -l results $pipestatus
rm -f -- "$BUILD_CONF"
echo "Build log: $BUILD_LOG"
if test $results[1] -ne 0
    echo "mkarchiso failed. Work directory: $WORK" >&2
    exit $results[1]
end
if test $results[2] -ne 0
    exit $results[2]
end

# Verify the installer against the actual ArchISO rootfs, not the build host.
# A cached AUR binary may still reference an obsolete KDE library SONAME.
set -l built_root "$WORK/x86_64/airootfs"
if not test -f "$built_root/usr/bin/calamares"
    echo "Cannot audit Calamares: built rootfs or installer is missing: $built_root" >&2
    exit 1
end
set -l link_log "$WORK.calamares-ldd.log"
echo "Checking Calamares shared libraries in the built rootfs..."
sudo chroot --userspec=65534:65534 "$built_root" /usr/bin/ldd /usr/bin/calamares 2>&1 | tee "$link_log"
set -l link_results $pipestatus
if test $link_results[1] -ne 0; or test $link_results[2] -ne 0; or not test -s "$link_log"
    echo "Calamares linkage audit could not complete: $link_log" >&2
    exit 1
end
if grep -Fq 'not found' "$link_log"
    echo "Calamares has missing shared libraries. Rebuild the reviewed Calamares package against the ISO's current libraries. Do not symlink incompatible SONAMEs." >&2
    exit 1
end
echo "Calamares executable linkage passed (GUI launch and installation still require testing)."
