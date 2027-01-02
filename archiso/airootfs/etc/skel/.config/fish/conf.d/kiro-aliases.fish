# Reviewed Kiro 26.12 shortcuts for interactive Fish sessions.
status is-interactive; or return
set -q EDITOR; or set -gx EDITOR nano

alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias cd..='cd ..'
alias pdw='pwd'
alias udpate='sudo pacman -Syyu'
alias upate='sudo pacman -Syyu'
alias updte='sudo pacman -Syyu'
alias updqte='sudo pacman -Syyu'
alias la='ls -a'
alias ll='ls -alhF'
alias l='ls'
alias l.="ls -A | grep -E '^\\.'"
alias listdir='ls -d */ > list'
alias grep='grep --color=auto'
alias egrep='egrep --color=auto'
alias fgrep='fgrep --color=auto'
alias ip='ip -color'
alias df='df -h'
alias free='free -mt'
alias sps='sudo pacman -S'
alias spr='sudo pacman -R'
alias sprs='sudo pacman -Rs'
alias spqo='sudo pacman -Qo'
alias spsii='sudo pacman -Sii'
alias u='sudo pacman -Syyu'
alias update='sudo pacman -Syyu'
alias upd='sudo pacman -Syu'
command -q paru; and alias upall='paru -Syu'
command -q paru; and alias upa='paru -Syu'
command -q paru; and alias upqll='paru -Syu'
command -q paru; and alias upal='paru -Syu'
command -q paru; and alias ua='paru -Syu'
alias big='expac -H M "%m\t%n" | sort -h | nl'
alias rip="expac --timefmt='%Y-%m-%d %T' '%l\t%n %v' | sort | tail -200 | nl"
alias riplong="expac --timefmt='%Y-%m-%d %T' '%l\t%n %v' | sort | tail -3000 | nl"
alias list='sudo pacman -Qqe'
alias listt='sudo pacman -Qqet'
alias listaur='sudo pacman -Qqem'
alias gitpkg='pacman -Q | grep -i "\-git"'
alias hw='hwinfo --short'
alias microcode='grep . /sys/devices/system/cpu/vulnerabilities/*'
alias howold='sudo lshw | grep -B 3 -A 8 BIOS'
alias audio="pactl info | grep 'Server Name'"
command -q kiro-probe; and alias probe='sudo kiro-probe'
alias sysfailed='systemctl list-units --failed'
alias kernel='ls /usr/lib/modules'
alias xd='ls /usr/share/xsessions'
alias xdw='ls /usr/share/wayland-sessions'
alias userlist='cut -d: -f1 /etc/passwd | sort'
alias ff='fastfetch'
alias jctl='journalctl -p 3 -xb'
alias lcalamares='bat /var/log/Calamares.log'
alias lpacman='bat /var/log/pacman.log'
alias lxorg='bat /var/log/Xorg.0.log'
alias lxorgo='bat /var/log/Xorg.0.log.old'
alias sc='systemctl'
alias scu='systemctl --user'
alias jr='journalctl'
alias jru='journalctl --user'
alias mirror='sudo reflector -f 30 -l 30 --number 10 --verbose --save /etc/pacman.d/mirrorlist'
alias mirrord='sudo reflector --latest 30 --number 10 --sort delay --save /etc/pacman.d/mirrorlist'
alias mirrors='sudo reflector --latest 30 --number 10 --sort score --save /etc/pacman.d/mirrorlist'
alias mirrora='sudo reflector --latest 30 --number 10 --sort age --save /etc/pacman.d/mirrorlist'
alias mirrorx='sudo reflector --age 6 --latest 20 --fastest 20 --threads 5 --sort rate --protocol https --save /etc/pacman.d/mirrorlist'
alias mirrorxx='sudo reflector --age 6 --latest 20 --fastest 20 --threads 20 --sort rate --protocol https --save /etc/pacman.d/mirrorlist'
command -q rate-mirrors; and alias ram='rate-mirrors --allow-root --disable-comments arch | sudo tee /etc/pacman.d/mirrorlist'
command -q rate-mirrors; and alias rams='rate-mirrors --allow-root --disable-comments --protocol https arch | sudo tee /etc/pacman.d/mirrorlist'
alias nlightdm="sudo $EDITOR /etc/lightdm/lightdm.conf"
alias npacman="sudo $EDITOR /etc/pacman.conf"
alias ncalamareslog="sudo $EDITOR /var/log/Calamares.log"
alias nmakepkg="sudo $EDITOR /etc/makepkg.conf"
alias nmkinitcpio="sudo $EDITOR /etc/mkinitcpio.conf"
alias nmirrorlist="sudo $EDITOR /etc/pacman.d/mirrorlist"
alias nchaoticmirrorlist="sudo $EDITOR /etc/pacman.d/chaotic-mirrorlist"
alias nsddm="sudo $EDITOR /etc/sddm.conf"
alias nsddmk="sudo $EDITOR /etc/sddm.conf.d/kde_settings.conf"
alias nsddmd="sudo $EDITOR /usr/lib/sddm/sddm.conf.d/default.conf"
alias nfstab="sudo $EDITOR /etc/fstab"
alias nnsswitch="sudo $EDITOR /etc/nsswitch.conf"
alias nsamba="sudo $EDITOR /etc/samba/smb.conf"
alias ngnupgconf="sudo $EDITOR /etc/pacman.d/gnupg/gpg.conf"
alias nhosts="sudo $EDITOR /etc/hosts"
alias nhostname="sudo $EDITOR /etc/hostname"
alias nresolv="sudo $EDITOR /etc/resolv.conf"
alias nb="$EDITOR ~/.bashrc"
alias nz="$EDITOR ~/.zshrc"
alias nf="$EDITOR ~/.config/fish/config.fish"
alias nfastfetch="$EDITOR ~/.config/fastfetch/config.jsonc"
alias nplymouth="sudo $EDITOR /etc/plymouth/plymouthd.conf"
alias nvconsole="sudo $EDITOR /etc/vconsole.conf"
alias nenvironment="sudo $EDITOR /etc/environment"
alias nloader="sudo $EDITOR /boot/efi/loader/loader.conf"
alias nalacritty="$EDITOR ~/.config/alacritty/alacritty.toml"
alias nkitty="$EDITOR ~/.config/kitty/kitty.conf"
command -q wget; and alias wget='wget -c'
alias yta-aac='yt-dlp --extract-audio --audio-format aac'
alias yta-best='yt-dlp --extract-audio --audio-format best'
alias yta-flac='yt-dlp --extract-audio --audio-format flac'
alias yta-mp3='yt-dlp --extract-audio --audio-format mp3'
alias ytv-best="yt-dlp -f 'bestvideo[ext=mp4]+bestaudio[ext=m4a]/bestvideo+bestaudio' --merge-output-format mp4"
alias give-me-azerty-be='sudo localectl set-x11-keymap be'
alias give-me-qwerty-us='sudo localectl set-x11-keymap us'
alias setlocale='sudo localectl set-locale LANG=en_US.UTF-8'
alias setlocales='sudo localectl set-x11-keymap be && sudo localectl set-locale LANG=en_US.UTF-8'
alias tobash="sudo chsh $USER -s /bin/bash && echo 'Done. Now log out.'"
alias tozsh="sudo chsh $USER -s /bin/zsh && echo 'Done. Now log out.'"
alias tofish="sudo chsh $USER -s /bin/fish && echo 'Done. Now log out.'"
alias bupskel='cp -Rf /etc/skel ~/.skel-backup-(date +%Y.%m.%d-%H.%M.%S)'
alias psa='ps auxf'
alias psgrep='ps aux | grep -v grep | grep -i -e VSZ -e'
command -q killall; and alias kc='killall conky'
command -q killall; and alias kp='killall polybar'
command -q killall; and alias kpi='killall picom'
command -q /usr/local/bin/kiro-fix-pacman-keys; and alias keyfix='/usr/local/bin/kiro-fix-pacman-keys'
command -q /usr/local/bin/kiro-fix-pacman-keys; and alias key-fix='/usr/local/bin/kiro-fix-pacman-keys'
command -q /usr/local/bin/kiro-fix-pacman-keys; and alias keys-fix='/usr/local/bin/kiro-fix-pacman-keys'
command -q /usr/local/bin/kiro-fix-pacman-keys; and alias fixkey='/usr/local/bin/kiro-fix-pacman-keys'
command -q /usr/local/bin/kiro-fix-pacman-keys; and alias fixkeys='/usr/local/bin/kiro-fix-pacman-keys'
command -q /usr/local/bin/kiro-fix-pacman-keys; and alias fix-key='/usr/local/bin/kiro-fix-pacman-keys'
command -q /usr/local/bin/kiro-fix-pacman-keys; and alias fix-keys='/usr/local/bin/kiro-fix-pacman-keys'
command -q /usr/local/bin/kiro-fix-pacman-conf; and alias fix-pacman-conf='/usr/local/bin/kiro-fix-pacman-conf'
command -q /usr/local/bin/kiro-fix-gpg-conf; and alias fix-pacman-keyserver='/usr/local/bin/kiro-fix-gpg-conf'
command -q /usr/local/bin/kiro-fix-mirrors; and alias fix-archlinux-mirrors='/usr/local/bin/kiro-fix-mirrors'
command -q gpg2; and alias gpg-check='gpg2 --keyserver-options auto-key-retrieve --verify'
command -q gpg2; and alias fix-gpg-check='gpg2 --keyserver-options auto-key-retrieve --verify'
command -q gpg2; and alias gpg-retrieve='gpg2 --keyserver-options auto-key-retrieve --receive-keys'
command -q gpg2; and alias fix-gpg-retrieve='gpg2 --keyserver-options auto-key-retrieve --receive-keys'
command -q hblock; and alias unhblock='hblock -S none -D none'
command -q xrdb; and alias merge='xrdb -merge ~/.Xresources'
alias update-fc='sudo fc-cache -fv'
alias rg='rg --sort path'
alias ssn='sudo shutdown now'
alias sr='reboot'
alias start-vmware='sudo systemctl enable --now vmtoolsd.service'
alias vmware-start='sudo systemctl enable --now vmtoolsd.service'
alias sv='sudo systemctl enable --now vmtoolsd.service'

alias ls='eza --icons --group-directories-first -1'
alias xls='eza -a --icons --color=always --group-directories-first'
alias xll='eza -lag --icons --color=always --group-directories-first --octal-permissions'
alias depends='pacman -Sii'
alias cpu='lscpu'
alias whichvga='lspci -k | grep -EA3 "VGA|3D|Display"'
alias neo='fastfetch'
alias clean='clear'
alias cls='clear'
command -q kiro-unlock; and alias unlock='kiro-unlock'
