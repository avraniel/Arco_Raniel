#!/usr/bin/env fish
# Require acceleration for physical-host install tests.
if test (count $argv) -ne 2; or not contains -- "$argv[1]" bios uefi
    echo 'Usage: fish scripts/qa-kvm.fish bios|uefi ISO_OR_VM_DIRECTORY' >&2
    exit 2
end
if not test -r /dev/kvm; or not test -w /dev/kvm
    echo 'KVM is unavailable to this user. Check virtualization and /dev/kvm permissions.' >&2
    exit 1
end
exec bash (dirname (status filename))/qemu-offline.sh $argv
