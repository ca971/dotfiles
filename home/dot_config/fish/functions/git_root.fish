# @file        home/dot_config/fish/functions/git_root.fish
# @description Get the root directory of the current Git repository.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function git_root --description 'Get the root directory of the current Git repository'
    set -l root (command git rev-parse --show-toplevel 2>/dev/null)
    if test -n "$root"
        printf '%s\n' "$root"
    else
        echo 'Not inside a Git repository' >&2
        return 1
    end
end
