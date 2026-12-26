# @file        home/dot_config/fish/functions/tempd.fish
# @description Create a temporary directory and cd into it.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function tempd --description 'Create a temporary directory and cd into it'
    set -l base $TMPDIR
    test -n "$base"; or set base /tmp
    set -l dir (mktemp -d "$base/tempd.XXXXXX"); or return 1
    cd -- "$dir"; or return 1
    echo "$dir"
end
