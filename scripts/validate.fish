#!/usr/bin/env fish
set -l root (realpath (dirname (status filename))/..)
set -l profile "$root/archiso"
set -l image "$profile/airootfs"
set -l skel "$image/etc/skel"
set -l installer "$image/etc/calamares"
set -g validation_failed 0

function problem
    printf 'FAIL: %s\n' "$argv" >&2
    set -g validation_failed 1
end

function require_line
    grep -Eq -- "$argv[2]" "$argv[1]"; or problem "Expected $argv[2] in $argv[1]"
end

echo "Phase 3.3 static source validation"
python3 "$root/scripts/check-shortcuts.py"; or problem "Invalid desktop shortcuts"
for file in profiledef.sh packages.x86_64 pacman.conf syslinux/syslinux.cfg efiboot/loader/loader.conf
    test -s "$profile/$file"; or problem "Missing profile file $file"
end
require_line "$profile/profiledef.sh" '^iso_name="arco_raniel-phase3\.3"$'
for package in zoom zapzap thunar kitty dolphin viber eza lazygit pipewire pipewire-pulse pipewire-alsa wireplumber plasma-nm plasma-pa sof-firmware wpa_supplicant base archlinux-keyring linux-zen linux-firmware firefox mpv flatpak vlc obs-studio gparted timeshift google-chrome visual-studio-code-bin wallpaper-cache audio-converter-pro proconvert-studio fastfetch btop kdenlive gimp libreoffice-fresh plasma-meta sddm quickshell-git calamares sudo fish networkmanager konsole neo-candy-icons-git neo-candy-papirus-carmine-icons-git \
               qt6-declarative qt6-tools qt6-multimedia qt6-multimedia-ffmpeg python python-pillow python-gobject curl cava libnotify libpulse brightnessctl ffmpeg kpackage
    grep -Fxq -- "$package" "$profile/packages.x86_64"; or problem "Missing required package $package"
end

require_line "$skel/.config/kdeglobals" '^Theme=neo-candy-papirus-carmine$'
for theme in neo-candy-icons neo-candy-papirus-carmine
    set -l archives "$root/packages/local-repo/x86_64/$theme-"*.pkg.tar.zst
    if test (count $archives) -ne 1
        problem "Expected one local package for icon theme $theme"
        continue
    end
    if not bsdtar -xOf "$archives[1]" "usr/share/icons/$theme/index.theme" >/dev/null
        problem "Icon theme index missing from $archives[1]"
    end
end

for target in default.target:graphical.target display-manager.service:sddm.service multi-user.target.wants/arco-raniel-liveuser.service:arco-raniel-liveuser.service
    set -l pair (string split -m1 : -- "$target")
    set -l destination (readlink "$image/etc/systemd/system/$pair[1]")
    string match -q -- "*/$pair[2]" "$destination"; or problem "Missing systemd link $pair[1]"
end

for file in .config/kdeglobals .config/kglobalshortcutsrc .config/kwinrc .config/plasmashellrc \
            .config/plasma-org.kde.plasma.desktop-appletsrc .config/autostart/raniel-shell.desktop \
            .config/quickshell/raniel-shell/shell.qml .config/quickshell/raniel-shell/modules/core/Style.qml \
            .local/share/kwin/effects/kwin6_effect_tv/metadata.json
    test -s "$skel/$file"; and not test -L "$skel/$file"; or problem "Missing or linked KDE asset $file"
end
for removed in .config/autostart/raniel-island.desktop .config/quickshell/dynamic-island
    test ! -e "$skel/$removed"; and test ! -L "$skel/$removed"; or problem "Deprecated Raniel Island path remains: $removed"
end
set -l split_flap ".local/share/plasma/plasmoids/io.github.mcgipro.splitflapboard"
for member in metadata.json contents/config/config.qml contents/config/main.xml \
              contents/ui/main.qml contents/ui/Board.qml contents/ui/ConfigAppearance.qml \
              contents/ui/FlapTile.qml contents/ui/ShapeBackdrop.qml
    test -s "$skel/$split_flap/$member"; or problem "Missing Split-Flap Board file $member"
end
require_line "$skel/$split_flap/metadata.json" '"Id":[[:space:]]*"io\.github\.mcgipro\.splitflapboard"'
require_line "$skel/.config/autostart/raniel-shell.desktop" '^Exec=sh -c "exec quickshell -n -p ~/\.config/quickshell/raniel-shell/shell\.qml"$'
if grep -Eq '/home/[^/]+/' "$skel/.config/autostart/raniel-shell.desktop" "$skel/.config/plasma-org.kde.plasma.desktop-appletsrc"
    problem "User-specific path in the staged desktop configuration"
end
for file in "$skel/Desktop/Install-Arco-Raniel.desktop" "$image/usr/share/applications/arco-raniel-install.desktop"
    test -s "$file"; or problem "Missing installer launcher $file"
    require_line "$file" '^Exec=sudo calamares$'
end

set -l live_sddm "$image/etc/sddm.conf.d/10-arco-raniel-autologin.conf"
require_line "$live_sddm" '^\[Autologin\]$'
require_line "$live_sddm" '^User=liveuser$'
require_line "$live_sddm" '^Session=plasma\.desktop$'
require_line "$live_sddm" '^Relogin=false$'
for path in "$image/usr/lib/sddm/sddm.conf.d/"* "$image/usr/lib/sddm.conf.d/"* "$image/etc/sddm.conf.d/"* "$image/etc/sddm.conf"
    if test -f "$path"; and test "$path" != "$live_sddm"
        if awk '/^[[:space:]]*\[/{a=($0 ~ /^[[:space:]]*\[Autologin\]/)} a && /^[[:space:]]*User[[:space:]]*=[[:space:]]*[^[:space:]#]/{found=1} END{exit !found}' "$path"
            problem "Unexpected autologin source $path"
        end
    end
end
require_line "$image/etc/systemd/system/arco-raniel-liveuser.service" '^ConditionPathIsMountPoint=/run/archiso/bootmnt$'

# Check the sequence and the named instance as separate configuration entries.
awk '
    /^- exec:/ { execute = 1; next }
    /^[^ #]/ { execute = 0 }
    execute && /^  - / {
        if (seen[$2]++) exit 1
        jobs[$2] = ++i
    }
    END {
        if (!(jobs["mount"] && jobs["mount"] < jobs["unpackfs"] &&
              jobs["unpackfs"] < jobs["shellprocess"] &&
              jobs["shellprocess"] < jobs["initcpiocfg"] &&
              jobs["initcpiocfg"] < jobs["shellprocess@arco-kernels"] &&
              jobs["shellprocess@arco-kernels"] < jobs["users"] &&
              jobs["users"] < jobs["displaymanager"] &&
              jobs["displaymanager"] < jobs["services-systemd"] &&
              jobs["services-systemd"] < jobs["bootloader"] &&
              jobs["bootloader"] < jobs["shellprocess@arco-cleanup"] &&
              jobs["shellprocess@arco-cleanup"] + 1 == jobs["umount"] &&
              jobs["umount"] == i)) exit 1
    }
' "$installer/settings.conf"; or problem "Invalid Calamares execution order"

awk '
    /^instances:$/ { section = 1; next }
    section && /^[^ #]/ && !/^- / { section = 0 }
    section && /^- module: shellprocess$/ { module = 1; next }
    section && /^- / { module = 0 }
    section && module && /^  id: arco-cleanup$/ { id = 1 }
    section && module && id && /^  config: shellprocess@arco-cleanup.conf$/ { registered++ }
    END { exit registered != 1 }
' "$installer/settings.conf"; or problem "Calamares cleanup instance is not registered"
for asset in slideshow.qml mountain-ridge.jpg alpine-lake.jpg
    test -s "$installer/branding/arco-raniel/$asset"; or problem "Missing Calamares slideshow asset $asset"
end
require_line "$installer/settings.conf" '^dont-chroot: false$'
set -l kernels "$installer/modules/shellprocess@arco-kernels.conf"
require_line "$kernels" 'mkinitcpio -p linux-zen"'
if grep -Fxq linux "$profile/packages.x86_64"
    problem "Unexpected standard kernel in Phase 3.3 manifest"
end
test ! -e "$image/etc/mkinitcpio.d/linux.preset"; or problem "Stale standard kernel preset"
require_line "$image/etc/mkinitcpio.d/linux-zen.preset" 'vmlinuz-linux-zen'
require_line "$image/etc/mkinitcpio.d/linux-zen.preset" 'initramfs-linux-zen\.img'
for bootcfg in syslinux/archiso_sys-linux.cfg syslinux/archiso_pxe-linux.cfg efiboot/loader/entries/01-archiso-linux.conf efiboot/loader/entries/02-archiso-speech-linux.conf grub/grub.cfg grub/loopback.cfg
    require_line "$profile/$bootcfg" 'vmlinuz-linux-zen'
    require_line "$profile/$bootcfg" 'initramfs-linux-zen\.img'
    if grep -Eq 'vmlinuz-linux([[:space:]]|$)|initramfs-linux\.img' "$profile/$bootcfg"
        problem "Stale standard kernel reference in $bootcfg"
    end
end
require_line "$installer/settings.conf" '^  config: shellprocess@arco-kernels\.conf$'
set -l cleanup "$installer/modules/shellprocess@arco-cleanup.conf"
require_line "$cleanup" '^dontChroot: true$'
require_line "$cleanup" '^ +test ! "\$\{ROOT\}" -ef / &&$'
require_line "$cleanup" '^ +mountpoint -q "\$\{ROOT\}" &&$'
require_line "$cleanup" '^ +chroot "\$\{ROOT\}" /usr/local/bin/arco-raniel-clean-installed install "\$\{USER\}"$'
set -l users "$installer/modules/users.conf"
require_line "$users" '^  shell: /usr/bin/fish$'
require_line "$installer/modules/services-systemd.conf" 'NetworkManager.service, action: enable, mandatory: true'
if grep -Eq '^[[:space:]]*- networkcfg$' "$installer/settings.conf"
    problem "Live network profiles must not be copied to the target"
end
set -l wants "$image/etc/systemd/system/multi-user.target.wants"
test -L "$wants/NetworkManager.service"; or problem "NetworkManager is disabled"
for service in iwd systemd-networkd
    test ! -L "$wants/$service.service"; or problem "Competing network service $service"
end
test (grep -xc viber "$profile/packages.x86_64") -eq 1; or problem "Expected exactly one Viber"
require_line "$skel/.config/mimeapps.list" '^inode/directory=org\.kde\.dolphin\.desktop;$'
require_line "$installer/branding/arco-raniel/branding.desc" '^    version: "3\.3"$'
require_line "$installer/modules/keyboard.conf" '^guessLayout: false$'
require_line "$image/etc/X11/xorg.conf.d/00-keyboard.conf" 'Option "XkbLayout" "fr"'
require_line "$skel/.config/kwinrc" '^karouselEnabled=false$'
require_line "$skel/.config/kwinrc" '^krohnkiteEnabled=true$'
require_line "$image/etc/xdg/autostart/arco-wallpaper.desktop" '^Exec=/usr/bin/python /usr/local/lib/arco-wallpaper.py$'
if grep -Eq '^(activityId|lastScreen)=' "$skel/.config/plasma-org.kde.plasma.desktop-appletsrc" "$skel/.config/plasmashellrc"
    problem "Captured desktop activity or screen in portable defaults"
end
set -l wallpaper /usr/share/wallpapers/ArcoRaniel/default.jpg
grep -Fq "file://$wallpaper" "$image/usr/local/lib/arco-wallpaper.py"; or problem "Missing Plasma wallpaper initializer"
test -s "$image$wallpaper"; or problem "Missing desktop wallpaper"
for config in plasma-org.kde.plasma.desktop-appletsrc plasmashellrc kscreenlockerrc
    grep -Fxq "Image=file://$wallpaper" "$skel/.config/$config"; or problem "Wallpaper mismatch in $config"
end
grep -Fxq "background=$wallpaper" "$image/usr/share/sddm/themes/breeze/theme.conf.user"; or problem "SDDM wallpaper mismatch"
for config in kitty/kitty.conf kitty/dank-theme.conf kitty/dank-tabs.conf fish/conf.d/kiro-aliases.fish
    cmp -s "$root/overlay/kde-defaults/.config/$config" "$skel/.config/$config"; or problem "Stale or missing $config"
end
fish -n "$skel/.config/fish/conf.d/kiro-aliases.fish"; or problem "Invalid Kiro aliases"
require_line "$users" '^doAutologin:[[:space:]]+false$'
require_line "$users" '^displayAutologin:[[:space:]]+true$'
require_line "$users" '^ +forbidden_names: \[ root, liveuser \]$'
require_line "$users" '^sudoersGroup:[[:space:]]+wheel$'
require_line "$users" '^ +minLength:[[:space:]]+[1-9]'
if grep -Eq '^[[:space:]]*(- name: nopasswdlogin|nopasswd_group:)' "$users"
    problem "Calamares grants passwordless login group membership"
end
require_line "$installer/modules/displaymanager.conf" '^  - sddm$'

for entry in shadow:400 sudoers.d/10-arco-raniel-liveuser:440 skel/Desktop/Install-Arco-Raniel.desktop:755
    set -l pair (string split -m1 : -- "$entry")
    grep -Fq -- "[\"/etc/$pair[1]\"]=\"0:0:$pair[2]\"" "$profile/profiledef.sh"
    or problem "Missing ISO owner/mode for /etc/$pair[1]"
end
for script in arco-raniel-liveuser arco-raniel-prepare-target arco-raniel-clean-installed
    test -x "$image/usr/local/bin/$script"; or problem "Script is not executable $script"
    grep -Fq -- "[\"/usr/local/bin/$script\"]=\"0:0:755\"" "$profile/profiledef.sh"
    or problem "Missing ISO owner/mode for $script"
    bash -n "$image/usr/local/bin/$script"; or problem "Invalid Bash syntax in $script"
end
set -l abbreviations "$skel/.config/fish/conf.d/arco-raniel-abbreviations.fish"
test -s "$abbreviations"; and fish -n "$abbreviations"; or problem "Missing or invalid Fish abbreviations"
bash -n "$profile/profiledef.sh"; or problem "Invalid Bash profile syntax"
for script in "$root/scripts/"*.fish
    fish -n "$script"; or problem "Invalid Fish syntax in $script"
end
set -l unsafe_modes (find "$skel" -type f -perm /022 -print)
if test (count $unsafe_modes) -gt 0
    problem "Writable skeleton files: $unsafe_modes"
end
set -l private_paths (find "$image/etc" "$image/root" "$skel" "$root/overlay" \
    \( -name '*.nmconnection' -o -name '.ssh' -o -name 'authorized_keys' -o -name '*_host_*_key' \
        -o -name 'private-keys-v1.d' -o -name 'secring.gpg' -o -name 'kwalletd' -o -name 'kscreen' \
        -o -name 'kwinoutputconfig.json' -o -name 'Cookies' -o -name 'Login Data' \
        -o -name '.mozilla' -o -name '.netrc' -o -name '.env' -o -name '.aws' \
        -o -name '*_history' -o -name 'fish_history' -o -name 'machine-id' \) -print | sort -u)
if test (count $private_paths) -gt 0
    problem "Potential private or machine-specific paths: $private_paths"
end
set -l secret_files (grep -rIlE -- '-----BEGIN ([A-Z0-9]+ )*PRIVATE KEY-----|(^|[^A-Z0-9])(AKIA|ASIA)[A-Z0-9]{16}([^A-Z0-9]|$)' "$image/etc" "$image/root" "$root/overlay")
if test (count $secret_files) -gt 0
    problem "Possible private keys or credentials in: $secret_files"
end
awk -F: '$2 != "" && $2 !~ /^[!*]/ { bad=1 } END { exit bad }' "$image/etc/shadow"
or problem "Unexpected password hashes in the ArchISO shadow overlay"

if test $validation_failed -ne 0
    exit 1
end
echo "Static checks passed. The cleanup job validates installed accounts, sudo, desktop ownership and live-only leakage in the mounted target."
echo "This run did not build, boot, or install an ISO."

if test (count $argv) -eq 0
    exit 0
end
if test (count $argv) -ne 2; or test "$argv[1]" != --iso
    echo "Usage: fish scripts/validate.fish [--iso PATH]" >&2
    exit 2
end
if not command -q xorriso; or not command -q unsquashfs
    echo "ISO inspection requires xorriso and unsquashfs." >&2
    exit 1
end
set -l iso (realpath -e -- "$argv[2]"); or exit 1
set -l scratch (mktemp -d "$root/out/.validate-iso.XXXXXXXX"); or exit 1
function audit_iso --argument-names iso scratch image root
    set -l payload "$scratch/airootfs.sfs"
    xorriso -report_about WARNING -osirrox on -indev "$iso" -extract /arch/x86_64/airootfs.sfs "$payload"; or return 1
    unsquashfs -lln "$payload" > "$scratch/paths"; or return 1

    set -l app usr/share/proconvert-studio
    unsquashfs -no-progress -d "$scratch/app" "$payload" "$app"; or return 1
    python3 "$root/scripts/proconvert-wheels.py" "$scratch/app/$app"; or return 1

    # Check the shipped libraries, including dynamically loaded installer modules.
    unsquashfs -no-progress -d "$scratch/elf" "$payload" usr/bin/calamares 'usr/lib/*.so*' usr/lib/libproxy usr/lib/calamares/modules; or return 1
    python3 "$root/scripts/check-calamares.py" "$scratch/elf"; or return 1

    # These are generated by ArchISO from profiledef.sh, not the source file ownership.
    require_line "$scratch/paths" '^-r--------[[:space:]]+0/0 .* squashfs-root/etc/shadow$'
    require_line "$scratch/paths" '^-r--r-----[[:space:]]+0/0 .* squashfs-root/etc/sudoers.d/10-arco-raniel-liveuser$'
    require_line "$scratch/paths" '^-rwxr-xr-x[[:space:]]+0/0 .* squashfs-root/etc/skel/Desktop/Install-Arco-Raniel.desktop$'
    for script in arco-raniel-liveuser arco-raniel-prepare-target arco-raniel-clean-installed
        require_line "$scratch/paths" "^-rwxr-xr-x[[:space:]]+0/0 .* squashfs-root/usr/local/bin/$script\$"
    end
    for member in etc/calamares/settings.conf etc/sddm.conf.d/10-arco-raniel-autologin.conf etc/skel/.config/autostart/raniel-shell.desktop etc/skel/.config/quickshell/raniel-shell/shell.qml usr/share/icons/neo-candy-icons/index.theme usr/share/icons/neo-candy-papirus-carmine/index.theme
        require_line "$scratch/paths" " squashfs-root/$member\$"
    end
    if grep -Eq ' squashfs-root/etc/skel/\.config/(autostart/raniel-island\.desktop|quickshell/dynamic-island(/|$))' "$scratch/paths"
        problem "ISO payload still contains Raniel Island"
    end
    if grep -E ' squashfs-root/(home/|root/|etc/).*(/\.ssh(/|$)|/authorized_keys$|/ssh_host_[^/]+_key$|/private-keys-v1\.d(/|$)|/\.mozilla(/|$)|\.nmconnection$|/Login Data$|/Cookies$|/\.netrc$|/\.aws(/|$))' "$scratch/paths"
        problem "ISO payload contains suspected private files"
    end
    # Compare critical files byte-for-byte, which also catches a stale ISO.
    for member in etc/calamares/settings.conf etc/calamares/modules/shellprocess@arco-kernels.conf etc/calamares/modules/shellprocess@arco-cleanup.conf \
                  etc/calamares/branding/arco-raniel/slideshow.qml etc/calamares/branding/arco-raniel/mountain-ridge.jpg \
                  etc/calamares/branding/arco-raniel/alpine-lake.jpg \
                  etc/calamares/modules/users.conf etc/sddm.conf.d/10-arco-raniel-autologin.conf \
                  etc/calamares/modules/services-systemd.conf etc/sddm.conf.d/20-arco-raniel-theme.conf \
                  usr/share/sddm/themes/breeze/theme.conf.user usr/share/wallpapers/ArcoRaniel/default.jpg \
                  etc/skel/.config/kitty/kitty.conf etc/skel/.config/kitty/dank-theme.conf etc/skel/.config/kitty/dank-tabs.conf \
                  etc/skel/.config/kscreenlockerrc etc/skel/.config/mimeapps.list etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc \
                  etc/skel/.config/fish/conf.d/kiro-aliases.fish etc/skel/.config/kdeglobals etc/skel/.config/fish/conf.d/arco-raniel-abbreviations.fish \
                  etc/skel/.config/autostart/raniel-shell.desktop etc/skel/.config/quickshell/raniel-shell/shell.qml \
                  usr/local/bin/arco-raniel-clean-installed usr/local/bin/arco-raniel-prepare-target
        unsquashfs -cat "$payload" "$member" > "$scratch/member"; or return 1
        cmp -s -- "$scratch/member" "$image/$member"; or problem "ISO payload differs from the current source for $member"
    end
    for member in metadata.json contents/config/config.qml contents/config/main.xml \
                  contents/ui/main.qml contents/ui/Board.qml contents/ui/ConfigAppearance.qml \
                  contents/ui/FlapTile.qml contents/ui/ShapeBackdrop.qml
        set -l path "etc/skel/.local/share/plasma/plasmoids/io.github.mcgipro.splitflapboard/$member"
        unsquashfs -cat "$payload" "$path" > "$scratch/member"; or return 1
        cmp -s -- "$scratch/member" "$image/$path"; or problem "ISO payload differs from the current source for $path"
    end
    # Inspect the actual boot files and package inventory, not just boot catalog.
    for bootfile in vmlinuz-linux-zen initramfs-linux-zen.img
        xorriso -report_about WARNING -osirrox on -indev "$iso" -extract "/arch/boot/x86_64/$bootfile" "$scratch/$bootfile"; or return 1
        test -s "$scratch/$bootfile"; or problem "Empty Zen boot artifact $bootfile"
    end
    xorriso -report_about WARNING -osirrox on -indev "$iso" -extract /arch/pkglist.x86_64.txt "$scratch/pkglist"; or return 1
    set -l conversion (sed -n '/^# ProConvert offline/,$p' "$root/archiso/packages.x86_64" | grep -E '^[a-z0-9_-]+$')
    for pkg in proconvert-studio $conversion zoom zapzap kitty thunar viber dolphin fish networkmanager pipewire pipewire-pulse wireplumber
        test (grep -c "^$pkg " "$scratch/pkglist") -eq 1; or problem "Expected one $pkg in ISO"
    end
    require_line "$scratch/pkglist" '^calamares 3\.4\.2-3$'
    require_line "$scratch/pkglist" '^linux-zen[[:space:]]'
    if grep -Eq '^linux[[:space:]]' "$scratch/pkglist"
        problem "Unexpected standard Linux in ISO package inventory"
    end
    xorriso -report_about WARNING -indev "$iso" -report_el_torito plain > "$scratch/boot"; or return 1
    require_line "$scratch/boot" 'El Torito boot img.*BIOS.* y '
    require_line "$scratch/boot" 'El Torito boot img.*UEFI.* y '
end
audit_iso "$iso" "$scratch" "$image" "$root"; or problem "Could not inspect ISO payload"
test ! -d "$scratch/elf"; or chmod u+w "$scratch/elf"; or exit 1
rm -rf -- "$scratch"; or exit 1
if test $validation_failed -ne 0
    exit 1
end
echo "ISO payload, selected permissions and BIOS/UEFI boot entries passed inspection. Boot and installation are still untested."
