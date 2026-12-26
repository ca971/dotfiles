# @file        home/dot_config/fish/functions/mkcd.fish
# @description Create a directory and cd into it.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function mkcd --description 'Create a directory and cd into it'
    if test (count $argv) -ne 1
        echo 'usage: mkcd <dir>' >&2
        return 2
    end
    mkdir -p -- $argv[1]; and cd -- $argv[1]
end
