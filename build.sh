#!/usr/bin/env bash
# Arco Raniel Phase 3.3 – guarded single-entry ISO builder.
set -Eeuo pipefail
shopt -s nullglob
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
REPO="$ROOT/packages/local-repo/x86_64"
REQUIRED="$ROOT/packages/manifests/phase3-local-required.txt"
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
say() { printf '\n==> %s\n' "$*"; }
usage() {
    cat <<'HELP'
Usage: bash build.sh [--check] [--install-deps] [--packages-from DIR] [--build-custom]

  --check              Read-only host and local-package preflight; no build.
  --install-deps       Ask pacman to perform a full Arch update and install build tools.
  --packages-from DIR  Import reviewed local package archives from DIR (repeatable).
  --build-custom       Build missing pinned Raniel app recipes with makepkg as your
                       regular user; makepkg may ask sudo to install dependencies.
  --help               Show this help.

No third-party AUR recipe is fetched or executed automatically. Review and build missing
third-party packages separately. A fresh clone alone lacks those archives.
Output: out/build.XXXXXXXX/ (ISO, SHA256SUMS, package manifest, build and audit logs).
HELP
}
check=false
install_deps=false
build_custom=false
imports=()
while (($#)); do
    case "$1" in
        --help|-h) usage; exit 0 ;;
        --check) check=true; shift ;;
        --install-deps) install_deps=true; shift ;;
        --build-custom) build_custom=true; shift ;;
        --packages-from)
            (($# >= 2)) && [[ -n $2 && $2 != --* ]] || fail '--packages-from needs a directory'
            imports+=("$2"); shift 2 ;;
        *) usage >&2; fail "unknown argument: $1" ;;
    esac
done
if $check && { $install_deps || $build_custom || ((${#imports[@]})); }; then
    fail '--check is read-only; do not combine it with preparation options'
fi
[[ $EUID != 0 ]] || fail 'run as a normal Arch user, not sudo/root'
[[ -r /etc/os-release ]] || fail 'cannot identify the build host'
# shellcheck disable=SC1091
. /etc/os-release
[[ ${ID:-} == arch && $(uname -m) == x86_64 ]] || fail 'an x86_64 Arch Linux build host is required'
[[ -f $ROOT/archiso/profiledef.sh && -s $REQUIRED ]] || fail 'incomplete Phase 3.3 checkout'
if $install_deps; then
    command -v sudo >/dev/null || fail 'sudo is required'
    say 'Updating Arch and installing build tools (pacman will ask for approval)'
    sudo pacman -Syu --needed archiso python binutils fish rsync libarchive xorriso squashfs-tools git base-devel sudo util-linux
fi
missing_tools=()
for cmd in mkarchiso python3 readelf fish rsync bsdtar xorriso unsquashfs git pacman repo-add makepkg sudo unshare flock sha256sum df; do
    command -v "$cmd" >/dev/null || missing_tools+=("$cmd")
done
(("${#missing_tools[@]}" == 0)) || fail "missing tools: ${missing_tools[*]}; rerun with --install-deps or install them yourself"
say 'Build filesystem space'
df -h -- "$ROOT"
available="$(df -Pk -- "$ROOT" | awk 'NR==2 {print $4}')"
[[ $available =~ ^[0-9]+$ ]] || fail 'could not measure available space'
if ((available < 50 * 1024 * 1024)); then
    printf 'WARNING: Less than 50 GiB free; a large ISO may exhaust disk space.\n' >&2
fi
# Inspect actual package metadata, not just filenames, and reject version ambiguity.
declare -A inventory=()
inventory_repo() {
    inventory=()
    local archive info name version
    for archive in "$REPO"/*.pkg.tar.zst; do
        [[ -f $archive && ! -L $archive ]] || fail "not a regular package archive: $archive"
        info="$(pacman -Qp -- "$archive")" || fail "invalid package: $archive"
        read -r name version <<< "$info"
        [[ $name && $version && $name =~ ^[a-zA-Z0-9@._+-]+$ ]] || fail "invalid metadata: $archive"
        [[ ! ${inventory[$name]+present} ]] || fail "multiple archives for $name; keep one reviewed version"
        inventory[$name]="$archive"
    done
}
import_packages() {
    local dir archive dest info name version
    local -A candidates=()
    dir="$(realpath -e -- "$1")" || fail "package directory not found: $1"
    [[ -d $dir ]] || fail "not a directory: $dir"
    [[ $dir != "$REPO" ]] || return 0
    local archives=("$dir"/*.pkg.tar.zst)
    (("${#archives[@]}" > 0)) || fail "no .pkg.tar.zst archives in $dir"
    for archive in "${archives[@]}"; do
        [[ -f $archive && ! -L $archive ]] || fail "not a regular archive: $archive"
        info="$(pacman -Qp -- "$archive")" || fail "invalid archive: $archive"
        read -r name version <<< "$info"
        [[ $name && $version && $name =~ ^[a-zA-Z0-9@._+-]+$ ]] || fail "invalid metadata: $archive"
        [[ ! ${candidates[$name]+present} ]] || fail "multiple input archives for $name"
        candidates[$name]="$archive"
        dest="$REPO/${archive##*/}"
        if [[ ${inventory[$name]+present} && ${inventory[$name]} != "$dest" ]]; then
            fail "another local archive for $name exists; review and remove the older version first"
        fi
        if [[ -e $dest || -L $dest ]]; then
            [[ -f $dest && ! -L $dest ]] && cmp -s -- "$archive" "$dest" ||
                fail "refusing to overwrite differing archive: $dest"
        fi
    done
    # Copy only after all inputs pass basic validation and conflict checks.
    for archive in "${archives[@]}"; do
        dest="$REPO/${archive##*/}"
        [[ -e $dest ]] || cp -- "$archive" "$dest"
    done
    inventory_repo
}
if ! $check; then
    mkdir -p -- "$REPO" "$ROOT/work" "$ROOT/out"
    # Serialize builds and preparation performed with this entrypoint.
    exec 9>"$ROOT/work/build.lock"
    flock -n 9 || fail 'another wrapper build is active in this checkout'
    inventory_repo
    for dir in "${imports[@]}"; do
        say "Import reviewed packages: $dir"
        import_packages "$dir"
    done
fi
inventory_repo
if $build_custom; then
    for pkg in wallpaper-cache audio-converter-pro proconvert-studio; do
        [[ ! ${inventory[$pkg]+present} ]] || continue
        if [[ $pkg == audio-converter-pro || $pkg == proconvert-studio ]]; then
            [[ ${inventory[python-customtkinter]+present} ]] && pacman -Q python-customtkinter >/dev/null 2>&1 ||
                fail 'prepare and stage python-customtkinter, and install it in the dedicated package build environment first; see docs/PHASE3-FIXED-APPS.md#customtkinter-dependency-recovery'
        fi
        say "Building pinned recipe: $pkg"
        build_dir="$(mktemp -d "$ROOT/work/pkg-$pkg.XXXXXXXX")"
        cp -- "$ROOT/packages/phase3/$pkg/PKGBUILD" "$build_dir/"
        mkdir -p "$build_dir/artifacts"
        (
            cd -- "$build_dir"
            PKGDEST="$build_dir/artifacts" makepkg --syncdeps --cleanbuild
        ) || fail "makepkg failed for $pkg; review dependencies and logs in $build_dir"
        import_packages "$build_dir/artifacts"
        [[ ${inventory[$pkg]+present} ]] || fail "recipe did not produce expected package: $pkg"
    done
fi
missing_packages=()
while IFS= read -r pkg || [[ -n $pkg ]]; do
    [[ -z $pkg || $pkg == \#* ]] && continue
    [[ ${inventory[$pkg]+present} ]] || missing_packages+=("$pkg")
done < "$REQUIRED"
if (("${#missing_packages[@]}" > 0)); then
    printf '\nMissing reviewed local archives:\n' >&2
    printf '  - %s\n' "${missing_packages[@]}" >&2
    fail 'stage these packages in packages/local-repo/x86_64/ or use --packages-from DIR; see docs/PHASE3-FIXED-APPS.md'
fi
say 'Required local-package inventory is complete'
(cd "$REPO" && sha256sum -c "$ROOT/packages/manifests/phase3.2/reviewed.sha256") || fail "reviewed archive mismatch"
if $check; then
    python3 "$ROOT/scripts/preflight-33.py"
    printf 'Host and package inventory preflight passed. No source/ISO was modified or built.\n'
    exit 0
fi
# Use a unique output directory so repeated builds do not overwrite existing ISOs.
run_dir="$(mktemp -d "$ROOT/out/build.XXXXXXXX")"
say "Building ISO in $run_dir"
sudo -v || fail 'sudo authorization failed'
ARCO_ISO_OUTPUT_DIR="$run_dir" fish "$ROOT/scripts/build-iso.fish" 2>&1 | tee "$run_dir/build.log"
isos=("$run_dir"/*.iso)
(("${#isos[@]}" == 1)) && [[ -s ${isos[0]} ]] || fail "expected exactly one nonempty ISO in $run_dir"
iso="${isos[0]}"
say 'Exporting the installed package manifest'
xorriso -report_about WARNING -osirrox on -indev "$iso" \
    -extract /arch/pkglist.x86_64.txt "$run_dir/pkglist.x86_64.txt"
[[ -s $run_dir/pkglist.x86_64.txt ]] || fail 'the ISO package manifest is empty'
say 'Generating SHA-256 checksum'
(cd -- "$run_dir"; sha256sum -- "${iso##*/}" > SHA256SUMS)
say 'Auditing the generated ISO'
fish "$ROOT/scripts/validate.fish" --iso "$iso" 2>&1 | tee "$run_dir/audit.log"
printf '\nISO build and artifact audit passed: %s\n' "$iso"
printf 'Checksum: %s/SHA256SUMS\nManifest: %s/pkglist.x86_64.txt\nLogs: %s/{build,audit}.log\n' "$run_dir" "$run_dir" "$run_dir"
printf 'Next: boot and install in fresh BIOS and UEFI test VMs, then verify the installed Zen kernel.\n'
