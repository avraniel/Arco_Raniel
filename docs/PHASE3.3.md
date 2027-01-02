# Phase 3.3 changelog and QA · 31 December 2026

**Release on hold.** Branch `feature/phase3.3-desktop` starts at 2666a68. Tests used a disposable raw copy of the clean Dec 30 recovered UEFI disk, copied firmware variables, no network and QEMU TCG. The guest was shut down and the copy discarded. No ISO was built.

## Desktop changes and evidence

- The captured desktops 301 and 327 used activity b324b3a8… and two fixed screen slots. The recovered account's activity manager listed only 0ea3d9f8… and Plasma reported desktop 328 with the image plugin and no Image key. The supplied JPEG matched the guest. The missing setting followed creation of a different desktop. The initial black frame also persisted during slow rendering, so its full duration cannot be attributed to configuration alone.
- Removed captured activity IDs and screen assignments. The KDE-only XDG autostart helper watches the Plasma service and desktop configuration file. It uses [Plasma scripting](https://develop.kde.org/docs/plasma/scripting/api/) to enumerate desktops and initialize empty image groups. It skips existing images and other plugins, and records completion per desktop. It leaves lock and greeter settings alone.
- Recovered desktop 328 accepted the default. A subsequent choice of KDE Next survived logout to SDDM and a UEFI reboot in the saved configuration. A newly created account showed Arco_Raniel with Raniel Shell. Creating and activating a second activity produced desktop 353, initially empty, then initialized automatically. Both activities had the correct Image. SDDM, desktop and lock screen showed the same artwork. The first render took time under emulation.
- Fixed the [18 shortcut conflicts](SHORTCUTS-3.3.md) in both overlay and skeleton. Updated the Krohnkite QML defaults in both source layers and the staged copy. KWin reported Krohnkite loaded and Karousel inactive. Existing accounts keep their shortcut preferences.
- SDDM previously read a US Xorg layout while Plasma forced French. A French system keyboard file gave Xorg the fr layout and the greeter accepted an AZERTY-specific credential. [Calamares keyboard configuration](https://github.com/calamares/calamares/blob/calamares/src/modules/keyboard/keyboard.conf) starts from that layout and retains the installer selection. Verify the generated target file in a fresh installation.
- Calamares now identifies version 3.3 instead of 2026.10. Updated ISO profile, volume label and validation. The reviewed package checksum list stays at Phase 3.2 because packages did not change.

## Package findings

Both Phase 1B and 1C archives contain and enable Burn-My-Windows TV 1.0, ID `kwin6_effect_tv`. Both metadata hashes match the shipped file. [TV Glitch](https://github.com/yuriizee/kwin-effect-tv-glitch) is a separate project. No NiriFlow script appears in either archive, the inventory or installed plugin directories. The host's Kiri describes itself as a niri-like Karousel fork. No evidence establishes that it is NiriFlow. No competing script or effect was added.

ProConvert 2.0.0 has LibreOffice, Poppler and Tesseract. Guest import checks found six optional modules absent.

| Feature | Missing Python module |
|---|---|
| PDF to Word | pdf2docx |
| Word and PowerPoint | docx, pptx |
| Image conversion and OCR | pdf2image, pytesseract |
| Translation | deep_translator |

The recovered guest had only afr and osd OCR data. Phase 3.3 now requests the nine OCR languages and Arch dependencies in `archiso/packages.x86_64`. The build stages four SHA-256 pinned wheels beside ProConvert and audits the combined application directory in the ISO. For offline staging, populate `work/wheels/` with the files in `packages/manifests/phase3.3/wheels.sha256`. Otherwise the build fetches missing wheels from PyPI. The read-only `bash build.sh --check` checks local archives and ABI compatibility without fetching wheels. French and English OCR need their language data. Keep optional workflows unverified until their packages can be reviewed and conversions tested. No runtime downloads were introduced.

## Regression scope and blockers

Source validation, shell syntax, desktop-entry validation, overlay reproduction and whitespace checks passed. The VM exercised the initializer and fresh account before the final removal of redundant screen metadata. Activity shortcuts were corrected and tested live. Resolve the pending clipboard preference. Retest the final skeleton on clean installations. Check splash delays and monitor hotplug. Verify accelerated TV, Magic Lamp and Geometry Change on hardware. llvmpipe results are inconclusive. The two older BIOS installs lacked boot code. Both firmware modes still need a clean install and disk-only boot. No publication or merge is approved.

## Accelerated Arch tests from Fish

Use an approved ISO after a separately authorized build. From the project root, substitute the actual path.

```fish
set iso /absolute/path/to/approved.iso
fish scripts/qa-kvm.fish bios "$iso"
fish scripts/qa-kvm.fish uefi "$iso"
```

The wrapper requires writable KVM and delegates to the offline Q35 launcher. Each ISO run creates a separate 64 GiB sparse virtual disk. UEFI uses private OVMF variables. Install to the virtual disk and shut down. For each run, reuse its printed directory with the corresponding command.

```fish
fish scripts/qa-kvm.fish bios /path/to/printed/bios-directory
fish scripts/qa-kvm.fish uefi /path/to/printed/uefi-directory
```

Verify GRUB without the ISO, AZERTY login, lock and unlock, Raniel Shell, Fish, tiling, wallpaper selection across logout and reboot, new account and activity, audio, networking policy and live-user cleanup. Run `python scripts/check-shortcuts.py --guest` inside the logged-in test VM with a copy of the script. KVM accelerates the CPU. The offline launcher does not provide physical GPU validation.
