# @file        home/dot_config/fish/functions/dstack.fish
# @description Show the directory stack with FZF selection.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function dstack --description 'Show the directory stack with FZF selection'
    set -l entries $PWD $dirprev[-1..1]

    if not type -q fzf
        set -l i 0
        for d in $entries
            printf '%d\t%s\n' $i "$d"
            set i (math $i + 1)
        end
        return
    end

    set -l dir (printf '%s\n' $entries | command fzf --header='📚 Directory stack' \
        --preview='eza --icons --tree --level=1 --color=always {} 2>/dev/null || ls {}')
    test -n "$dir"; and cd "$dir"
end
