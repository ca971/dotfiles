# @file        home/dot_config/fish/functions/is_git_repo.fish
# @description Check if a path is inside a Git repository.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function is_git_repo --description 'Check if a path is inside a Git repository'
    set -l dir $PWD
    test -n "$argv[1]"; and set dir $argv[1]
    command git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1
end
