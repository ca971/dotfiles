# @file        home/dot_config/fish/functions/separator.fish
# @description Generate a separator line of a given character and width.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function separator --description 'Generate a separator line of a given character and width'
    set -l char '─'
    test -n "$argv[1]"; and set char $argv[1]
    set -l width $COLUMNS
    test -n "$width"; or set width 80
    test -n "$argv[2]"; and set width $argv[2]

    repeat_str "$char" "$width"
    echo
end
