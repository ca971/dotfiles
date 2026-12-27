# @file        home/dot_config/fish/functions/cdroot.fish
# @description Navigate to the Git root directory.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function cdroot --description 'Navigate to the Git root directory'
    set -l root (command git rev-parse --show-toplevel 2>/dev/null)
    if test -n "$root"
        cd "$root"
    else
        echo 'Not inside a Git repository' >&2
    end
end
