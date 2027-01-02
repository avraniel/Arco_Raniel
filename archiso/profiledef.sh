#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="arco_raniel-phase3.3"
iso_label="ARCO_RANIEL_3_3"
iso_publisher="Arco_Raniel"
iso_application="Arco_Raniel Phase 3.3 KDE (Linux Zen) Live ISO"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="arch"
buildmodes=('iso')
bootmodes=('bios.syslinux'
           'uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'xz' '-Xbcj' 'x86,arm64' '-b' '1M' '-Xdict-size' '1M' '-one-file-system')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/root"]="0:0:750"
  ["/root/.automated_script.sh"]="0:0:755"
  ["/usr/local/bin/arco-raniel-liveuser"]="0:0:755"
  ["/usr/local/bin/arco-raniel-clean-installed"]="0:0:755"
  ["/usr/local/bin/arco-raniel-prepare-target"]="0:0:755"
  ["/etc/skel/Desktop/Install-Arco-Raniel.desktop"]="0:0:755"
  ["/etc/sudoers.d/10-arco-raniel-liveuser"]="0:0:440"
  ["/root/.gnupg"]="0:0:700"
  ["/usr/local/bin/choose-mirror"]="0:0:755"
  ["/usr/local/bin/Installation_guide"]="0:0:755"
  ["/usr/local/bin/livecd-sound"]="0:0:755"
)
