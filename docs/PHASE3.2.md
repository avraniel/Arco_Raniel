# Phase 3.2 — Desktop Polish, Applications and Hardware Fixes

This branch starts from the installed Phase 3.1.1 profile. Its Calamares 3.4.2-3 archive is unchanged and links to KPMcore 26.12.0 (SONAME 14). Linux Zen remains the sole kernel. The interactive Fish abbreviation `install-linux` is available after installation.

## Inventory review

The [package comparison](../packages/manifests/phase3.2/inventory.tsv) uses only package names from the September 22 Phase 1B archive and the successful Phase 3.1.1 build manifest. Of 1,717 original packages, 527 were explicit and five were foreign. Phase 3.1.1 contained 1,198 packages. It lacked 295 explicit packages and 351 other packages from the capture. The 127 additions include the newer desktop and custom application suite.

* Restore Kitty, Thunar and Zoom. Add ZapZap. Keep one Viber package and Dolphin as the directory handler. GVfs supports Thunar volumes and trash.
* Restore eza, bat, expac, hwinfo, lshw and yt-dlp for reviewed commands. Include lazygit for the current Fish shortcut.
* Leave extra browsers, desktop environments, Kiro distribution tooling, repository keyrings, alternative kernels, vendor drivers, printing stacks and optional VPN plug-ins out of this change. Allow pacman to select dependencies.

The local resolver selected 1,254 packages with all 1,198 baseline names retained. This is a dependency plan. Check the actual manifest from each build.

## Package provenance

The [reviewed hashes](../packages/manifests/phase3.2/reviewed.sha256) cover the two preserved packages and the cached Chaotic-AUR Zoom 7.3.0-1 and ZapZap 7.5.3-1 archives. Both new archives matched the local repository hashes and passed detached signature verification using the Arch host keyring. Their executables and desktop entries were checked. No new repository is enabled on the ISO. Compiled packages stay local. Review licensing before redistribution and refresh pins only after reviewing replacements.

## Shell and desktop

The capture listed kiro-fish-config and Kitty but contained neither configuration. The September and December Kiro packages define the same alias names. The current Fish configuration loads Kiro through the Caelestia user file and removes conflicting l, ll and la abbreviations. The overlay follows that order, preserves Git and kernel abbreviations and uses the reviewed Kiro commands. Optional helpers are guarded. Shortcuts for skipping integrity checks, force-removing dependencies, deleting locks or logs, overwriting user files, changing display managers without prompts and discarding Git changes are excluded. The Kitty configuration includes both theme files and omits the empty cursor threshold setting.

The captured wallpaper is the shared initial Plasma, lock screen and Breeze SDDM image. Raniel Shell continues following later desktop changes for the lock screen. SDDM keeps the system image. No personal wallpaper path or user session is required.

NetworkManager uses the standard wpa_supplicant backend and systemd-resolved. Standalone iwd and networkd activation links are removed. Calamares skips importing live connection profiles. The target checks Fish, network activation, PipeWire sockets, WirePlumber and desktop file ownership.

## Offline acceptance

Run `bash build.sh --check`, then `bash build.sh` as a regular Arch user with working sudo. Use the resulting audited ISO for both commands.

```bash
scripts/qemu-offline.sh bios "$iso"
scripts/qemu-offline.sh uefi "$iso"
```

Each run uses a fresh 64 GiB virtual disk and no network adapter. Launch Calamares, install to the virtual disk and shut down. Run the printed disk-only command to check GRUB, SDDM and Plasma. Verify the three backgrounds, widgets, Raniel Shell, Kitty tabs and theme, Dolphin directory handling, Thunar, Zoom, ZapZap, Viber and custom apps. Check the login shell, shortcuts and audio in the installed session.

```fish
getent passwd $USER
abbr --show
type ll sps ff
xdg-mime query default inode/directory
systemctl is-active NetworkManager systemd-resolved
nmcli general status
systemctl --user is-active pipewire.socket pipewire-pulse.socket wireplumber.service
wpctl status
pacman -Q linux-zen viber zoom zapzap thunar kitty
```

Check physical Wi-Fi and audio separately on target hardware. Both firmware installation tests and hardware checks remain pending. Do not publish.
