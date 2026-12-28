# Phase 3 – fixed applications and two installed kernels (development branch)

Raniel approved a fixed package set, without adding a Calamares application or kernel chooser. Keep every Phase 2.1 package and preserve the Plasma Wayland, Raniel Shell, Split-Flap Board, installer and installed-account safeguards. The live medium retains the established standard Linux kernel boot entries; the installed system must ship both standard Linux and Linux Zen and offer both from GRUB. This is a personal build profile; no public binary distribution is approved.

## Fixed additions
- Linux Zen (alongside existing Linux), Firefox, MPV, Flatpak, VLC, OBS Studio, GParted and Timeshift. Git and Python are already included.
- Additional approved applications: Fastfetch (`fastfetch`), btop (`btop`), Kdenlive (`kdenlive`), GIMP (`gimp`), and LibreOffice Fresh (`libreoffice-fresh`). Install all five by default from Arch Extra; test their functionality in the installed desktop.
- Google Chrome and proprietary Visual Studio Code: reviewed local packages `google-chrome` and `visual-studio-code-bin`, built/downloaded from authorized sources for personal use only. Check redistribution rights before any public ISO. Do not silently replace them with Chromium or Code OSS.
- Raniel Shell and Split-Flap Board: retain existing overlay. Compare with upstream and update only after a KDE Wayland regression test.
- Wallpaper Cache, Audio Converter Pro, ProConvert Studio: pinned source PKGBUILD drafts in `packages/phase3/`. Do not run upstream installers as root or fetch dependencies at application launch. Audio Converter's startup pip call is removed for managed packaging; ProConvert stores its config in the user's XDG configuration directory. Optional ProConvert conversion/OCR dependencies must be reviewed and made available for full features.
- Raniel Karaoke is pending access to its Arch/Linux source. ArchLinux Tweak Tool is pending a review of its privileged changes and repository signature policy. Do not bundle Windows-only, Niri-specific or private projects without authorization and compatibility checks.

## Build on the Arch machine
1. Keep the existing Phase 2.1 checkout and ISO as recovery. Use this branch in a separate clean checkout.
2. Review exact pinned sources, dependency package names/availability, licenses and PKGBUILDs. Build the three recipes as a normal user in clean Arch build environments. Resolve AUR dependencies as reviewed local packages; do not disable official signature verification. Run upstream tests and launch each package on Plasma before staging it.
3. Stage exactly one version of each required local package (including Chrome, VS Code, Quickshell, Calamares and existing theme packages as applicable) under `packages/local-repo/x86_64/`. No credentials or binary artifacts should be committed to Git. The existing development local repository signature policy remains a release blocker; use signed packages before public distribution.
4. Run existing sync/validation/build commands from README. The build will stop if the five requested local app packages are missing or ambiguous. Do not use bootstrap on the checked-in profile. The intended artifact is `out/arco_raniel-phase3-YYYY.MM.DD-x86_64.iso`.
5. Check SHA-256, audit ISO with `fish scripts/validate.fish --iso PATH`, boot a fresh QEMU guest with UEFI and BIOS, install offline, and test the installed desktop. Confirm no live-user account or passwordless sudo survives. Test both GRUB kernel entries independently using `uname -r` and `pacman -Q linux linux-zen`. Confirm both default/fallback initramfs exist. Test all app launchers, browser functionality, Flatpak setup, audio conversion and PDF/OCR workflows as a non-root user. Test upgrade/reboot of both kernels.

Do not merge or publish until the build, both boots and application smoke tests pass. No selector is required. This branch is source work, not a built ISO; runtime checks remain outstanding.
