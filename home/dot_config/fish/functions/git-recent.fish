# @file        home/dot_config/fish/functions/git-recent.fish
# @description Show recent activity across all branches.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function git-recent --description 'Show recent activity across all branches'
    set -l days 7
    if test (count $argv) -ge 1; and test -n "$argv[1]"
        set days $argv[1]
    end
    printf '\n  📋 Git activity (last %s days)\n\n' "$days"
    command git log --all --oneline --graph --since="$days days ago" --format='%C(auto)%h %C(blue)%an %C(dim)%ar%C(auto)%d %s'
end
