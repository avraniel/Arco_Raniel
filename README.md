# Arco_Raniel — Phase 2

Arco_Raniel Phase 2 is an ArchISO-based KDE Plasma live image and Calamares
installer. The profile is based on ArchISO **releng** and includes the project's
boot scaffolding, installer configuration, KDE overlays and local packages.

## Included from the captures

- portable KDE/Plasma defaults
- keyboard shortcuts and Plasma layout
- sanitized KWin configuration
- Phase 1C KWin effects/scripts and visual assets
- [Raniel Shell](https://github.com/avraniel/Raniel-Shell) (replacing Raniel Island), pinned from `main` commit `eb763fa864febe70b0b5d35692946071a235f57c`
- theme/color/icon/cursor assets captured from the user account
- host package manifests for review
- local pacman repository skeleton for AUR/custom packages

## Explicitly excluded

- KScreen/monitor topology and output UUIDs
- `kwinoutputconfig.json`
- NetworkManager saved connections and Wi-Fi credentials
- Bluetooth pairings
- audio device routing
- KDE Wallet/authentication material
- browser/session/private key data

Wi-Fi and Bluetooth *support* remains in the package manifest; only
machine-specific credentials/pairings are excluded.

## Build the Phase 2.1 profile

On the Arch build machine, open the project directory containing this README.
The supplied profile already includes the project-specific Calamares and boot
configuration.

```fish
cd ~/Projects/Arco_Raniel-Phase2/Arco_Raniel-Phase2
fish scripts/sync-overlay.fish
fish scripts/validate.fish
fish scripts/show-plan.fish
```

Confirm the local package repository is ready before building. Use
`bootstrap-archiso.fish` only when intentionally refreshing the releng scaffolding
and reapplying the project-specific profile changes.

## Local repository

Current foreign/AUR candidates are listed in:

`packages/manifests/aur-foreign-explicit.txt`

Build those packages in a clean Arch build environment, review PKGBUILDs and
licenses, then put the resulting `*.pkg.tar.zst` files in:

`packages/local-repo/x86_64/`

Run:

```fish
fish scripts/build-local-repo.fish
```

## ISO build

After validation:

```fish
fish scripts/build-iso.fish
```

Output goes to `out/`.

## Bundled Plasma widgets

[Split-Flap Board](https://github.com/avraniel/kdewidget) is available under
**Add Widgets** in the live session and in new installations. The bundled
Plasma 6 package is version 1.8 from upstream commit
`efa3bff7d674e5fcd04934e1f1ce9ad9e71cafcf`.

## Installation and verification

The live image opens Plasma Wayland as `liveuser` and includes the desktop
installer launcher. Calamares defaults to a password-protected installed
account and offers automatic login as an explicit selection. Its final job
checks installed login policy and removes live-only configuration.

See [Phase 2.1 testing and QEMU recovery](docs/PHASE2.1-TESTING.md) for the
build, artifact audit, installation regression and existing guest recovery.
See [Phase 3 Kiro recommendations](docs/PHASE3-KIRO-RECOMMENDATIONS.md) for
future build tooling.
