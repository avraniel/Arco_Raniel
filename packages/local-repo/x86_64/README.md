# Arco_Raniel local repository

Place built `*.pkg.tar.zst` packages here, then run:

    fish scripts/build-local-repo.fish

Phase 2 records the current foreign/AUR candidates in
`packages/manifests/aur-foreign-explicit.txt`.

Do not put AUR source trees directly in the ISO repository. Build packages in a
clean environment, review their PKGBUILDs/licenses, then place only the resulting
packages here.
