#!/usr/bin/env fish
set -l ROOT (realpath (dirname (status filename))/..)
set -l REPO "$ROOT/packages/local-repo/x86_64"

if not command -q repo-add
    echo "repo-add is missing. Install pacman tools first."
    exit 1
end

set -l pkgs $REPO/*.pkg.tar.zst
if test (count $pkgs) -eq 0
    echo "No *.pkg.tar.zst packages in $REPO"
    echo "This is expected until your AUR/custom packages are built."
    exit 0
end

rm -f "$REPO/arco-raniel.db" "$REPO/arco-raniel.files"
rm -f "$REPO/arco-raniel.db.tar.zst" "$REPO/arco-raniel.files.tar.zst"

repo-add "$REPO/arco-raniel.db.tar.zst" $pkgs; or exit 1
echo "✓ Local repository database created."
