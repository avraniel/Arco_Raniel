<div align="center">

<img src="branding/arco-raniel-logo.png" alt="Arco Raniel logo" width="144" />

# ARCO RANIEL

### Arch Linux, shaped for a distinctive Plasma desktop.

**ArchISO · KDE Plasma 6 · Wayland · Raniel Shell · Calamares**

[![Arch Linux](https://img.shields.io/badge/BASE-ARCH%20LINUX-101318?style=for-the-badge&logo=archlinux&logoColor=ef4444)](https://archlinux.org/)
[![KDE Plasma](https://img.shields.io/badge/DESKTOP-PLASMA%206-101318?style=for-the-badge&logo=kde&logoColor=ef4444)](https://kde.org/plasma-desktop/)
[![Project](https://img.shields.io/badge/STATUS-PHASE%203.1%20DEV-9f1724?style=for-the-badge)](docs/PHASE3-FIXED-APPS.md)
[![License](https://img.shields.io/badge/LICENSE-SEE%20COMPONENTS-101318?style=for-the-badge)](#project-notes)

*A personal, reproducible Arch-based desktop image with curated KDE defaults, custom visuals, and a graphical installation path.*

[Explore Features](#experience) · [Build an ISO](#build-your-own-iso) · [Testing Guide](docs/PHASE2.1-TESTING.md) · [Raniel Shell](https://github.com/avraniel/Raniel-Shell)

</div>

---

## The vision

**Arco Raniel** turns a carefully crafted Arch Linux + KDE Plasma setup into a portable live image and installable desktop. Rather than copying a machine wholesale, it captures reusable visual and workflow choices while excluding personal accounts, credentials, and hardware-specific state.

> **Project stage:** Phase 3.1 development branch — fixed application suite and a single Linux Zen kernel. This repository does **not** claim a published, production-ready ISO release. Build, boot, installation, and hardware compatibility should be independently verified before daily use.

## Experience

| Desktop foundation | Visual identity | Built-in workflow |
| :--- | :--- | :--- |
| **Arch Linux / ArchISO releng** — reproducible live-image profile | **KDE Plasma 6 on Wayland** — curated panels, shortcuts, KWin settings, and effects | **Calamares** — graphical installer accessible from the live desktop |
| **[Raniel Shell](https://github.com/avraniel/Raniel-Shell)** — custom Quickshell desktop layer | **Color, icon and cursor assets** — captured and normalized for reuse | **[Split-Flap Board](https://github.com/avraniel/kdewidget)** — bundled Plasma widget |
| **Fish shell tooling** — repeatable build and validation scripts | **Phase 1C visuals** — layered over portable KDE defaults | **Local package repository** — custom / AUR build artifacts for the image |

### Screenshots

**Actual screenshots are not included yet.** Once a Phase 3.1 live session and installed desktop are verified, add real captures here: desktop overview, Raniel Shell controls, and the Calamares installer. Avoid substituting mockups for actual screenshots without labeling them.

## Build your own ISO

**Target:** x86_64 Arch Linux, a normal user with sudo, internet for package acquisition, and adequate disk space (50 GiB free recommended). This is a development/personal-use build, not a released ISO.

### Quick build (Phase 3.1)

```bash
git clone --branch feature/phase3.1-single-zen https://github.com/avraniel/Arco_Raniel.git
cd Arco_Raniel
bash build.sh
```

The single Zen profile keeps the previous application suite. After a successful installed-system boot, Fish's `install-linux` shortcut optionally adds standard Linux and regenerates GRUB. The previous dual-kernel branch and ISO remain available. The installation failure on Phase 3 has not yet been diagnosed; this is a simplification, not a proven fix.

The [build script](build.sh) runs preflight, builds the local repository, syncs the desktop overlay, validates the configuration, runs ArchISO, writes a SHA-256 checksum, and audits the output. Each run gets a unique directory under `out/build.XXXXXXXX/`.

**First build:** the clone does not include reviewed compiled AUR/custom archives. Put the packages listed in [required local packages](packages/manifests/phase3-local-required.txt), plus their non-official dependencies, in `packages/local-repo/x86_64/`. Use the source and license review steps in the [Phase 3 guide](docs/PHASE3-FIXED-APPS.md). This script will **stop** rather than omit required apps or execute unreviewed third-party AUR recipes.

If you have the reviewed package folder from an earlier build, import it directly:

```bash
bash build.sh --packages-from /path/to/reviewed-packages --build-custom
```

`--build-custom` builds missing pinned package recipes for Wallpaper Cache, Audio Converter Pro and ProConvert Studio (review them first; makepkg may prompt to install dependencies). Before building Audio Converter Pro and ProConvert Studio, prepare the [pinned CustomTkinter dependency recipe](packages/phase3/python-customtkinter/PKGBUILD) using the [dependency recovery guide](docs/PHASE3-FIXED-APPS.md#customtkinter-dependency-recovery). It does not resolve or build arbitrary AUR dependencies. Do not copy the full pacman cache or mixed package versions into the local repository.

Optional commands:

```bash
bash build.sh --check          # read-only host and archive inventory check
bash build.sh --install-deps   # full Arch update and build-tool installation, then build
bash build.sh --help
```

Use a dedicated build machine or VM if you do not want makepkg or pacman to change your daily system. No USB writing, partitioning, or installation on the host is performed by the script. Do not run `scripts/bootstrap-archiso.fish`: it can overwrite the checked-in customized profile.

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
| [Phase 3 fixed apps and build](docs/PHASE3-FIXED-APPS.md) | Current development profile and validation steps |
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
