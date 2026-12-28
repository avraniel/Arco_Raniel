if status is-interactive
    abbr --add gd 'git diff'
    abbr --add ga 'git add .'
    abbr --add gc 'git commit -am'
    abbr --add gl 'git log'
    abbr --add gs 'git status'
    abbr --add gst 'git stash'
    abbr --add gsp 'git stash pop'
    abbr --add gp 'git push'
    abbr --add gpl 'git pull'
    abbr --add gsw 'git switch'
    abbr --add gsm 'git switch main'
    abbr --add gb 'git branch'
    abbr --add gbd 'git branch -d'
    abbr --add gco 'git checkout'
    abbr --add gsh 'git show'

    abbr --add l 'ls'
    abbr --add ll 'ls -l'
    abbr --add la 'ls -a'
    abbr --add lla 'ls -la'

    # Kernel management: keep existing user/Kiro commands when present.
    if not abbr --query kernels; and not type -q kernels
        abbr --add kernels 'ls /usr/lib/modules'
    end

    if not abbr --query update-grub; and not type -q update-grub
        abbr --add update-grub 'sudo grub-mkconfig -o /boot/grub/grub.cfg'
    end

    # Install standard Linux alongside Zen; preserve normal pacman prompts.
    # Refuse to run on the ArchISO live session and regenerate GRUB only on success.
    if not abbr --query install-linux; and not type -q install-linux
        abbr --add install-linux 'if mountpoint -q /run/archiso/bootmnt; echo "Boot the installed system first."; else; sudo pacman -Syu --needed linux; and sudo grub-mkconfig -o /boot/grub/grub.cfg; end'
    end

    if command -q lazygit
        abbr --add lg 'lazygit'
    end
end
