# @file        home/dot_config/fish/functions/git-wt-remove.fish
# @description Remove a Git worktree interactively.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function git-wt-remove --description 'Remove a Git worktree interactively'
    if not type -q fzf
        command git worktree list
        return
    end

    set -l wt (command git worktree list | command grep -v '(bare)' | command fzf --header='🌳 Select worktree to remove' | command awk '{print $1}')

    if test -n "$wt"
        read -l -P "Remove worktree: $wt? [y/N] " answer
        if string match -qi y -- "$answer"
            command git worktree remove "$wt"
            echo "Worktree removed: $wt"
        end
    end
end
