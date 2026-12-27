# @file        home/dot_config/fish/functions/lowercase.fish
# @description Convert a string to lowercase.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function lowercase --description 'Convert a string to lowercase'
    printf '%s' "$(string lower -- "$argv[1]")"
end
