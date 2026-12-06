#!/usr/bin/env fish
set -l ROOT (realpath (dirname (status filename))/..)

if test (count $argv) -eq 1; and test "$argv[1]" = --isos
    if test -d "$ROOT/out"
        find "$ROOT/out" -maxdepth 1 -type f -name '*.iso' -print -delete; or exit 1
    end
    echo "ISO cleanup complete."
    exit 0
end

if test (count $argv) -ne 0
    echo "Usage: fish scripts/clean.fish [--isos]" >&2
    exit 2
end

set -l mounts (findmnt -rn -o TARGET); or exit 1
for mount in $mounts
    if test "$mount" = "$ROOT/work"; or string match -q -- "$ROOT/work/*" "$mount"
        printf 'Build work contains a mounted filesystem: %s\n' "$mount" >&2
        exit 1
    end
end
rm -rf -- "$ROOT/work"; or exit 1
echo "✓ Build work directory removed. ISO output was preserved."
