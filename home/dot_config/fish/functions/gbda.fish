# @file        home/dot_config/fish/functions/gbda.fish
# @description Delete local branches already merged into the default branch.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function gbda --description 'Delete local branches already merged into the default branch'
    set -l base (git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | string replace 'origin/' '')
    test -n "$base"; or set base main
    set -l merged (git branch --merged $base | string replace -r '^\s*' '' | string match -rv '^\*|^\+|^'$base'$')
    if test (count $merged) -eq 0
        echo 'gbda: no merged branches to delete'
        return 0
    end
    git branch -d -- $merged
end
