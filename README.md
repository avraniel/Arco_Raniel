# Arco_Raniel

Arco_Raniel is an ArchISO-based KDE Plasma live system with the Calamares installer.

## ISO releases

Download the two ISO parts and the SHA-256 checksum from the Releases page. Keep them in the same folder and run:

```sh
cat arco_raniel-phase2.1-2026.12.06-x86_64.iso.part00 arco_raniel-phase2.1-2026.12.06-x86_64.iso.part01 > arco_raniel-phase2.1-2026.12.06-x86_64.iso
sha256sum -c arco_raniel-phase2.1-2026.12.06-x86_64.iso.sha256
```

Boot the reconstructed ISO after the checksum reports `OK`.
