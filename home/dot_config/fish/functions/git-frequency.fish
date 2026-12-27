# @file        home/dot_config/fish/functions/git-frequency.fish
# @description Show code frequency (additions/deletions per week).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function git-frequency --description 'Show code frequency (additions/deletions per week)'
    command git log --format=format: --numstat | command awk '{add+=$1; del+=$2} END {printf "  Added: %d lines\n  Deleted: %d lines\n  Net: %+d lines\n", add, del, add-del}'
end
