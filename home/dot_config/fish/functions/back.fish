# @file        home/dot_config/fish/functions/back.fish
# @description Go back N directories.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function back --description 'Go back N directories'
    set -l count 1
    test -n "$argv[1]"; and set count $argv[1]
    set -l path ''
    set -l i 0
    while test $i -lt $count
        set path "$path../"
        set i (math $i + 1)
    end
    cd "$path"
end
