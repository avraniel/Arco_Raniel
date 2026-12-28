<div align="center">

<img src="branding/arco-raniel-logo.png" alt="Arco Raniel logo" width="144" />

# ARCO RANIEL

### Arch Linux, shaped for a distinctive Plasma desktop.

**ArchISO · KDE Plasma 6 · Wayland · Raniel Shell · Calamares**

[![Arch Linux](https://img.shields.io/badge/BASE-ARCH%20LINUX-101318?style=for-the-badge&logo=archlinux&logoColor=ef4444)](https://archlinux.org/)
[![KDE Plasma](https://img.shields.io/badge/DESKTOP-PLASMA%206-101318?style=for-the-badge&logo=kde&logoColor=ef4444)](https://kde.org/plasma-desktop/)
[![Project](https://img.shields.io/badge/STATUS-PHASE%202.1-9f1724?style=for-the-badge)](docs/PHASE2.1-TESTING.md)
[![License](https://img.shields.io/badge/LICENSE-SEE%20COMPONENTS-101318?style=for-the-badge)](#project-notes)

*A personal, reproducible Arch-based desktop image with curated KDE defaults, custom visuals, and a graphical installation path.*

[Explore Features](#experience) · [Build an ISO](#build-your-own-iso) · [Testing Guide](docs/PHASE2.1-TESTING.md) · [Raniel Shell](https://github.com/avraniel/Raniel-Shell)

</div>

---

## The vision

**Arco Raniel** turns a carefully crafted Arch Linux + KDE Plasma setup into a portable live image and installable desktop. Rather than copying a machine wholesale, it captures reusable visual and workflow choices while excluding personal accounts, credentials, and hardware-specific state.

> **Project stage:** Phase 2.1 source and testing workflow. This repository does **not** claim a published, production-ready ISO release. Build, boot, installation, and hardware compatibility should be independently verified before daily use.

## Experience

| Desktop foundation | Visual identity | Built-in workflow |
| :--- | :--- | :--- |
| **Arch Linux / ArchISO releng** — reproducible live-image profile | **KDE Plasma 6 on Wayland** — curated panels, shortcuts, KWin settings, and effects | **Calamares** — graphical installer accessible from the live desktop |
| **[Raniel Shell](https://github.com/avraniel/Raniel-Shell)** — custom Quickshell desktop layer | **Color, icon and cursor assets** — captured and normalized for reuse | **[Split-Flap Board](https://github.com/avraniel/kdewidget)** — bundled Plasma widget |
| **Fish shell tooling** — repeatable build and validation scripts | **Phase 1C visuals** — layered over portable KDE defaults | **Local package repository** — custom / AUR build artifacts for the image |

### Screenshots

**Actual screenshots are not included yet.** Once a Phase 2.1 live session and installed desktop are verified, add real captures here: desktop overview, Raniel Shell controls, and the Calamares installer. Avoid substituting mockups for actual screenshots without labeling them.

## Phase 3 development — Quick ISO Builder

The [Phase 3 development branch](https://github.com/avraniel/Arco_Raniel/tree/feature/phase3-fixed-apps-dual-kernel) introduces the fixed application suite, Linux + Linux Zen, and a single Bash build entrypoint. The main branch remains Phase 2.1; Phase 3 is not a tested ISO release.

On an x86_64 Arch Linux build machine:

```bash
git clone --branch feature/phase3-fixed-apps-dual-kernel https://github.com/avraniel/Arco_Raniel.git
cd Arco_Raniel
bash build.sh
```

**First-build prerequisite:** prepare the reviewed local package archives. The clone does not include them. The script supports `--packages-from DIR` to import packages and `--build-custom` to build the pinned Raniel recipes. Run `bash build.sh --help` for preflight and dependency options; see the [Phase 3 build instructions](https://github.com/avraniel/Arco_Raniel/tree/feature/phase3-fixed-apps-dual-kernel#build-your-own-iso) before running the build.

## Build your own ISO

**Target environment:** an Arch Linux build machine with working `sudo`, `fish`, `archiso`, `rsync`, and the repository's required local package artifacts. See the [complete testing guide](docs/PHASE2.1-TESTING.md) before building.

Clone the repository:

```bash
git clone https://github.com/avraniel/Arco_Raniel.git
cd Arco_Raniel
```

Install the main build tools on Arch Linux:

```bash
sudo pacman -S --needed archiso fish rsync
```

Review and prepare custom/AUR packages from [the foreign package manifest](packages/manifests/aur-foreign-explicit.txt). Build packages only after reviewing their PKGBUILDs, licensing, and trusted sources, then place the required `*.pkg.tar.zst` archives in `packages/local-repo/x86_64/`. The project validation checks for required theme packages; a fresh checkout may not contain the necessary built archives.

From the repository root:

```bash
fish scripts/build-local-repo.fish
fish scripts/sync-overlay.fish
fish scripts/validate.fish
fish scripts/show-plan.fish
fish scripts/build-iso.fish
```

The build script handles its own repository injection, synchronization, and validation; the individual steps above make inspection easier. Successful images are written under `out/` with the Phase 2.1 ISO name. **Do not run `scripts/bootstrap-archiso.fish` casually:** it refreshes releng scaffolding and can overwrite project-specific files.

### Test before installation

The [Phase 2.1 guide](docs/PHASE2.1-TESTING.md) includes:

- Source validation and optional ISO artifact auditing
- Fresh QEMU/KVM live boot and installation tests
- SDDM login, administrator account, and live-user cleanup checks
- Installed KDE, Wayland, Raniel Shell, icons, and widget verification
- Guidance for recovering an earlier test VM

Treat all steps as validation instructions, **not** a blanket guarantee of tested hardware or a successful release.

## What stays portable

**Included:** reusable Plasma layout and shortcuts, sanitized KWin preferences, visual assets, shell configuration, package manifests, installer integration, and the local package repository structure.

**Intentionally excluded:** saved Wi-Fi networks and passwords, Bluetooth pairing data, KScreen monitor identities and output UUIDs, audio-device routing, KDE Wallet/authentication material, browser sessions, and private keys.

This distinction keeps the image personalized **without embedding a specific computer's secrets and device topology**.

## Project map

```text
Arco_Raniel/
├── archiso/       # Live image and installer profile
├── overlay/       # KDE defaults, visuals, Raniel Shell
├── packages/      # Package manifests and local repository
├── scripts/       # Fish build, sync, validation, cleanup tools
├── branding/      # Existing project logo
└── docs/          # Phase notes, testing, future recommendations
```

### Documentation

| Resource | Purpose |
| :--- | :--- |
| [Phase 2 integration notes](docs/PHASE2-NOTES.md) | Capture scope, layering, package and signing caveats |
| [Phase 2.1 testing / recovery](docs/PHASE2.1-TESTING.md) | ISO audits, VM installation checks, login regression |
| [Phase 3 recommendations](docs/PHASE3-KIRO-RECOMMENDATIONS.md) | Proposed future build improvements |

## Project notes

- **Development-stage signing:** the local package repository uses `SigLevel = Optional TrustAll` in the development build path. Configure appropriate signing and trust for a public release.
- **No universal installer guarantee:** test boot media and backups on disposable or virtual disks before attempting installation on a real machine.
- **Component licensing:** this repository contains configurations, third-party packages, and visual assets with potentially different licenses. Review each component's upstream license before redistribution; do not assume one repo-wide license.
- **Upstream credit:** built on [Arch Linux](https://archlinux.org/), [ArchISO](https://gitlab.archlinux.org/archlinux/archiso), [KDE Plasma](https://kde.org/plasma-desktop/), [Quickshell](https://quickshell.org/), and [Calamares](https://calamares.io/).

---

<div align="center">

**Made with care for a fast, personal KDE desktop.**

[Source Code](https://github.com/avraniel/Arco_Raniel) · [Report an Issue](https://github.com/avraniel/Arco_Raniel/issues) · [Raniel Shell](https://github.com/avraniel/Raniel-Shell)

</div>
