# Phase 2 integration notes

1. `repository-explicit-from-host.txt` is an inventory/reference list, not a
   promise to install all 523 host packages into the live image.
2. `arco-raniel-live-packages.txt` is the curated live-session addition list.
3. Phase 1C visual assets overlay Phase 1B assets.
4. The KWin baseline is sanitized to avoid known output UUID/tiling topology.
5. Raniel Shell replaces Raniel Island as the Quickshell overlay; saved Wi-Fi
   connections and Bluetooth pairings remain excluded.
6. The local repository is intentionally unsigned during development
   (`Optional TrustAll`). Release builds should use package/repository signing.
7. The build bootstraps from `/usr/share/archiso/configs/releng` because Archiso
   profile details evolve; this avoids shipping stale bootloader scaffolding.
