# @file        home/dot_config/fish/functions/git-wt-add.fish
# @description Create a Git worktree for a branch (parallel development).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function git-wt-add --description 'Create a Git worktree for a branch (parallel development)'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: git-wt-add <branch> [path]' >&2
        return 2
    end
    set -l branch $argv[1]
    set -l wt_path "../$branch"
    if test (count $argv) -ge 2; and test -n "$argv[2]"
        set wt_path $argv[2]
    end

    if command git show-ref --verify --quiet "refs/heads/$branch" 2>/dev/null
        command git worktree add "$wt_path" "$branch"
    else
        command git worktree add -b "$branch" "$wt_path"
    end
    echo "Worktree created: $branch → $wt_path"
end
