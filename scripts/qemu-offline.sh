#!/usr/bin/env bash
# Start a fresh installer VM, or boot its installed disk without the ISO.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
[[ $# == 2 && ( $1 == bios || $1 == uefi ) ]] || {
    echo 'Usage: scripts/qemu-offline.sh bios|uefi ISO_OR_VM_DIRECTORY' >&2
    exit 2
}
mode=$1
media=$(realpath -e -- "$2")
args=(-machine q35 -m 4096 -smp 4 -nic none -vga virtio -device ich9-intel-hda -device hda-duplex,audiodev=sound -audiodev none,id=sound)
if [[ -r /dev/kvm && -w /dev/kvm ]]; then
    args+=(-accel kvm -cpu host)
else
    args+=(-accel tcg -cpu max)
fi
if [[ -d $media ]]; then
    vm=$media
    [[ -f $vm/disk.qcow2 && $(cat "$vm/firmware") == "$mode" ]] || exit 2
else
    [[ -f $media && $media == *.iso ]] || exit 2
    mkdir -p "$root/work"
    vm=$(mktemp -d "$root/work/qemu-$mode.XXXXXXXX")
    echo "$mode" > "$vm/firmware"
    qemu-img create -f qcow2 "$vm/disk.qcow2" 64G
    args+=(-cdrom "$media" -boot once=d)
    if [[ $mode == uefi ]]; then
        cp /usr/share/edk2/x64/OVMF_VARS.4m.fd "$vm/vars.fd"
    fi
fi
if [[ $mode == uefi ]]; then
    args+=(-drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd
           -drive "if=pflash,format=raw,file=$vm/vars.fd")
fi
printf 'Boot installed disk with %q %q %q\n' "$0" "$mode" "$vm"
exec qemu-system-x86_64 "${args[@]}" -drive "file=$vm/disk.qcow2,if=virtio,format=qcow2"
