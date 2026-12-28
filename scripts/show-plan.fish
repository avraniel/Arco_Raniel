#!/usr/bin/env fish
set -l ROOT (realpath (dirname (status filename))/..)
echo "Arco_Raniel Phase 3.1"
echo "===================="
echo "Official host package candidates:"
wc -l "$ROOT/packages/manifests/repository-explicit-from-host.txt"
echo "Foreign/AUR candidates:"
cat "$ROOT/packages/manifests/aur-foreign-explicit.txt"
echo
echo "Local repository:"
ls -lh "$ROOT/packages/local-repo/x86_64"
echo
echo "Build order:"
echo "  1. Use the checked-in profile (do not run bootstrap)"
echo "  2. Build/review AUR packages and place *.pkg.tar.zst in local-repo/x86_64"
echo "  3. fish scripts/build-local-repo.fish"
echo "  4. fish scripts/sync-overlay.fish"
echo "  5. fish scripts/validate.fish"
echo "  6. fish scripts/build-iso.fish"
