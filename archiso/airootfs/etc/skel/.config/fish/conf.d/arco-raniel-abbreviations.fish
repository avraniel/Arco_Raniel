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

    if command -q lazygit
        abbr --add lg 'lazygit'
    end
end
