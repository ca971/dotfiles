# @file        home/dot_config/fish/functions/recent.fish
# @description Open a recent directory from directory history via FZF.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function recent --description 'Open a recent directory from directory history via FZF'
    if not type -q fzf
        set -l i 0
        for d in $PWD $dirprev[-1..1]
            test $i -ge 20; and break
            printf '%d\t%s\n' $i "$d"
            set i (math $i + 1)
        end
        return
    end

    if type -q zoxide
        set -l dir (command zoxide query --list --score 2>/dev/null | \
            command awk '{print $2}' | \
            command fzf --header='🕐 Recent directories' \
                --preview='eza --icons --tree --level=1 --color=always {} 2>/dev/null || ls {}')
        test -n "$dir"; and cd "$dir"
    else
        dstack
    end
end
