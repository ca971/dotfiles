# @file        home/dot_config/fish/functions/grhh.fish
# @description Hard-reset the current branch after showing context and confirming.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function grhh --description 'Hard-reset the current branch after showing context and confirming'
    set -l branch (command git rev-parse --abbrev-ref HEAD 2>/dev/null)
    if test $status -ne 0 -o -z "$branch"
        echo 'Not in a git repository' >&2
        return 1
    end
    set -l commit (command git rev-parse --short HEAD 2>/dev/null)
    test -z "$commit"; and set commit unknown

    printf '\n  ⚠️  Hard reset: %s at %s\n' "$branch" "$commit"
    printf '  This discards staged and unstaged changes to tracked files.\n'
    printf '  Untracked files are left alone.\n\n'
    command git status --short --branch

    read -l -P "Discard all tracked changes and reset $branch to $commit? [y/N] " answer
    if not string match -qi y -- "$answer"
        echo 'Hard reset cancelled'
        return 1
    end

    command git reset --hard HEAD
end
