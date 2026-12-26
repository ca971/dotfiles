# @file        home/dot_config/fish/functions/nato.fish
# @description Spell text with the NATO phonetic alphabet.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function nato --description 'Spell text with the NATO phonetic alphabet'
    set -l alphabet a b c d e f g h i j k l m n o p q r s t u v w x y z
    set -l names alpha bravo charlie delta echo foxtrot golf hotel india juliett kilo lima mike november oscar papa quebec romeo sierra tango uniform victor whiskey xray yankee zulu
    for c in (string lower -- (string join '' -- $argv) | string split '')
        set -l i (contains -i -- $c $alphabet)
        if test -n "$i"
            echo $names[$i]
        else if test "$c" = ' '
            echo
        else
            echo $c
        end
    end
end
