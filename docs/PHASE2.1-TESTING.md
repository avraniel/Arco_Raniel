# Arco_Raniel Phase 2.1 installer and login testing

A read-only inspection of the existing QEMU disk found two separate failures. The old Calamares sequence used `shellprocess@arco-cleanup` without registering the instance. The installed files, including its creation unit, console override, sudo exception and desktop shortcut, were still present. After the attempted workaround, SDDM's drop-in directory still held `10-arco-raniel-autologin.conf.disabled`, which contained `User=liveuser`. The guest's `/etc/sddm.conf` contained just `Session=plasma` in its autologin section. The vendor drop-in used an empty user and the SDDM systemd service had its packaged command with no local override. The extracted guest SDDM binary opened the renamed file in an isolated configuration test. It stopped opening it after the file moved outside the drop-in directory. [SDDM configuration reader](https://github.com/sddm/sddm/blob/develop/src/common/ConfigReader.cpp) · [Calamares instance configuration](https://calamares.euroquis.nl/docs/deploy-configuration)

The inherited `arco-raniel-liveuser.service` had no boot-media guard and its executable could create the account if it was absent. Its executable did not write SDDM drop-ins. The installed boot record starts at 20:22:19 on October 4. The live home was created at 20:22:22, when the first live-user login was recorded. That chronology and the enabled creation unit place account creation on the installed boot. The installed administrator was also in `nopasswdlogin`. The guest's PAM files used the packaged SDDM configuration. The live profile had a separate SSH override enabling password and root logins.

## Desktop assets in the profile

The shipped skeleton includes the Plasma panel and widgets, shortcuts, KWin configuration, the TV and geometry effects, color schemes and Quickshell. Package-provided themes, cursors, fonts and systemd user services remain available through the existing manifest. No custom SDDM theme, Fish startup file or user-specific systemd unit is present in the overlay. The panel config referenced a wallpaper under a personal home directory, and the image is absent from both the overlay and the old guest. Phase 2.1 removes that path so Plasma can use its packaged wallpaper. The Phase 2.1 icon update ships Neo Candy Papirus Carmine and its parent theme as local packages. The Kiro Sweet window decoration lacks matching assets in the inspected overlay. Verify the actual appearance during the graphical test.

## Build and inspect

Run these commands from the Arch build machine with working sudo, ArchISO, Fish, rsync and the existing local repository. Use the checked-in profile tree. The bootstrap script refreshes releng scaffolding and can overwrite the project-specific profile.

```fish
cd ~/Projects/Arco_Raniel-Phase2/Arco_Raniel-Phase2
fish scripts/sync-overlay.fish
fish scripts/validate.fish
fish scripts/build-iso.fish
```

The corrected build uses the filename pattern `out/arco_raniel-phase2.1-YYYY.MM.DD-x86_64.iso`. In Fish, set `iso` to the exact build filename printed by mkarchiso, then inspect the artifact and record a checksum.

```fish
set iso out/arco_raniel-phase2.1-(date +%Y.%m.%d)-x86_64.iso
fish scripts/validate.fish --iso "$iso"
sha256sum "$iso"
```

The optional artifact audit requires xorriso and unsquashfs and space for the compressed rootfs alongside the ISO. It checks boot catalog entries, selected shipped permissions, sensitive filenames and agreement with current source files.

## Fresh QEMU regression

The fresh 40 GiB disk is `out/arco-raniel-phase2.1-regression.qcow2`. To create it on another machine only when absent, use:

```fish
test -e out/arco-raniel-phase2.1-regression.qcow2; or qemu-img create -f qcow2 out/arco-raniel-phase2.1-regression.qcow2 40G
```

Launch the live ISO. The one-line commands preserve the project's KVM, q35, virtio, GTK GL, audio and network settings.

```fish
qemu-system-x86_64 -enable-kvm -machine q35 -cpu host -smp 4 -m 4096 -device virtio-vga-gl -display gtk,gl=on -device intel-hda -device hda-duplex -nic user,model=virtio-net-pci -drive file=out/arco-raniel-phase2.1-regression.qcow2,if=virtio,format=qcow2 -cdrom "$iso" -boot order=d
```

1. Confirm that the ISO automatically logs in to `liveuser`. In Konsole, run `whoami`, `echo $XDG_SESSION_TYPE`, `mountpoint /run/archiso/bootmnt` and `pgrep -a quickshell`. Check the panels, widgets, title bars, KWin effects and launcher. Verify networking and live sudo.
2. Launch **Install Arco_Raniel** from the desktop. Install to the fresh virtual disk using a new username such as `phase21test` and a password. Leave automatic login unchecked. Confirm the installer succeeds and reports that cleanup validated the administrator.
3. Shut down the VM completely. Boot it with the disk-only command below. Confirm the SDDM greeter appears and login requires the new user's password.
4. After logging in, verify Wayland, Quickshell, window effects, panels and widgets. Check the SDDM theme, available wallpapers, icons, cursors, fonts, Konsole and any expected user services. Compare the same features in the live session.
5. Run the installed checks below. Reboot the same disk once more and confirm the greeter and password login again.
6. If testing opt-in autologin, repeat the install on another fresh disk and select automatic login. Confirm SDDM starts the newly created user and the live account and files are absent.

```fish
qemu-system-x86_64 -enable-kvm -machine q35 -cpu host -smp 4 -m 4096 -device virtio-vga-gl -display gtk,gl=on -device intel-hda -device hda-duplex -nic user,model=virtio-net-pci -drive file=out/arco-raniel-phase2.1-regression.qcow2,if=virtio,format=qcow2 -boot c
```

Run these commands from the installed user's terminal. `sudo -n true` should fail after `sudo -k`. The second sudo command should prompt and print `root`. The `getent` query should print nothing.

```fish
whoami
id
echo $XDG_SESSION_TYPE
pgrep -a quickshell
findmnt /
mountpoint /run/archiso/bootmnt
systemctl is-active sddm
systemctl get-default
getent passwd liveuser
test ! -e /home/liveuser; and echo "Live home absent"
test ! -e ~/Desktop/Install-Arco-Raniel.desktop; and echo "Live launcher absent"
systemctl list-unit-files arco-raniel-liveuser.service livecd-talk.service pacman-init.service
sudo pacman-key --list-keys
stat -c '%U:%G %a %n' ~/.config/kdeglobals ~/.config/quickshell/dynamic-island/shell.qml
sudo -k
sudo -n true
sudo whoami
sudo journalctl -b -u sddm --no-pager
```

## Recover the existing QEMU installation

Use a persistent QCOW2 overlay to repair and reboot a disposable copy of the installed VM. Shut down any other VM using the original disk first. The overlay uses the existing disk as a read-only backing file.

```fish
cd ~/Projects/Arco_Raniel-Phase2/Arco_Raniel-Phase2
test -e out/arco-raniel-recovery.qcow2; or qemu-img create -f qcow2 -F qcow2 -b (realpath out/arco-raniel-test.qcow2) out/arco-raniel-recovery.qcow2
qemu-system-x86_64 -enable-kvm -machine q35 -cpu host -smp 4 -m 4096 -device virtio-vga-gl -display gtk,gl=on -device intel-hda -device hda-duplex -nic user,model=virtio-net-pci -drive file=out/arco-raniel-recovery.qcow2,if=virtio,format=qcow2 -boot c
```

Inside the **guest**, switch to a TTY with Ctrl+Alt+F3 and sign in as `niel`. Confirm the commands are running on the installed virtual disk. Look for an active `[Autologin]` section with `User=liveuser`, including in files with renamed extensions. SDDM reads vendor drop-ins, local drop-ins, then `/etc/sddm.conf`.

```fish
findmnt /
systemd-detect-virt --vm
sudo -k; and sudo whoami
sudo systemctl cat sddm
sudo grep -RnsE '^\[Autologin\]|^[[:space:]]*(User|Session|Relogin)[[:space:]]*=' /etc/sddm.conf /etc/sddm.conf.d /usr/lib/sddm/sddm.conf.d /usr/lib/sddm.conf.d
sudo journalctl -b -u sddm --no-pager
```

For the verified disk state, back up the main file and drop-in directory, then move the offending file entirely outside that directory. If the diagnostic output shows any other nonempty autologin user, identify and back up that file before changing its setting.

```fish
set backup (sudo mktemp -d /root/arco-raniel-sddm.XXXXXXXX)
test -n "$backup"; and sudo cp -a /etc/sddm.conf /etc/sddm.conf.d "$backup/"; and sudo mv /etc/sddm.conf.d/10-arco-raniel-autologin.conf.disabled "$backup/"; and sudo ls -la "$backup"; and sudo reboot
```

After the reboot, log in as `niel` through the SDDM greeter using Plasma Wayland. In Konsole, run `sudo -k` and `sudo whoami`. Proceed once it prompts and prints `root`.

To transfer the updated cleanup tool without granting guest access to your host workspace, create a small read-only ISO on the host. Shut down the recovery VM, then run:

```fish
xorriso -as mkisofs -R -J -V ARCO_RECOVERY -o out/arco-raniel-recovery-tools.iso archiso/airootfs/usr/local/bin/arco-raniel-clean-installed
qemu-system-x86_64 -enable-kvm -machine q35 -cpu host -smp 4 -m 4096 -device virtio-vga-gl -display gtk,gl=on -device intel-hda -device hda-duplex -nic user,model=virtio-net-pci -drive file=out/arco-raniel-recovery.qcow2,if=virtio,format=qcow2 -cdrom out/arco-raniel-recovery-tools.iso -boot c
```

Sign in graphically again. The recovery mode checks that this is an active Wayland session opened by the regular SDDM PAM service. Back up the account databases, relevant system configuration, desktop launchers and live home in a root-only archive before cleanup. The archive can contain password hashes and live-session data.

```fish
set backup (sudo mktemp -d /root/arco-raniel-cleanup.XXXXXXXX)
sudo tar -cpf "$backup/before-cleanup.tar" -C / etc home/liveuser home/niel/Desktop/Install-Arco-Raniel.desktop usr/share/applications/arco-raniel-install.desktop
sudo chmod 600 "$backup/before-cleanup.tar"
sudo tar -tf "$backup/before-cleanup.tar" | head
```

Once the backup succeeds, mount the tools ISO and run cleanup.

```fish
sudo mkdir -p /run/arco-recovery
sudo mount -o ro /dev/disk/by-label/ARCO_RECOVERY /run/arco-recovery
sudo bash /run/arco-recovery/arco-raniel-clean-installed recover niel "$XDG_SESSION_ID"
sudo umount /run/arco-recovery
```

If `tar` reports a missing launcher because it was already removed, verify the archive succeeded for the paths that exist before running cleanup. The old guest's Quickshell autostart still points at `/home/liveuser`. Update just that entry as the logged-in user if the old line is present.

```fish
cp -a ~/.config/autostart/raniel-island.desktop ~/.config/autostart/raniel-island.desktop.pre-phase2.1
sed -i 's|^Exec=quickshell -p /home/liveuser/.config/quickshell/dynamic-island$|Exec=sh -c "exec quickshell -p ~/.config/quickshell/dynamic-island"|' ~/.config/autostart/raniel-island.desktop
sudo reboot
```

Repeat the installed checks and confirm SDDM prompts again. Keep the recovery overlay and the root-only backups until the repair is verified.

## Restore the icon theme on a VM installed before the icon update

The previous ISO selected Neo Candy Papirus Carmine in KDE without shipping its
packages. The updated profile ships both the theme and its parent. For an
existing installation, attach `out/arco-raniel-icon-packages.iso` by adding
`-cdrom out/arco-raniel-icon-packages.iso` to the disk-only QEMU command. Keep
the installed VM disk as the boot device.

Run these commands in the guest from the affected Plasma user's terminal.

```fish
sudo mkdir -p /mnt/arco-icons
sudo mount -o ro /dev/disk/by-label/ARCO_ICONS /mnt/arco-icons; and sudo pacman -U /mnt/arco-icons/*.pkg.tar.zst; and kwriteconfig6 --file kdeglobals --group Icons --key Theme neo-candy-papirus-carmine
sudo umount /mnt/arco-icons
```

Sign out and back in to reload icons across Plasma and running applications.
