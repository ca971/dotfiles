# @file        home/dot_config/fish/functions/repeat_str.fish
# @description Repeat a string N times.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function repeat_str --description 'Repeat a string N times'
    set -l count 1
    test -n "$argv[2]"; and set count $argv[2]
    printf '%s' "$(string repeat -n $count -- "$argv[1]")"
end
