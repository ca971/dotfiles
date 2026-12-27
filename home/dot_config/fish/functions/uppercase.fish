# @file        home/dot_config/fish/functions/uppercase.fish
# @description Convert a string to uppercase.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function uppercase --description 'Convert a string to uppercase'
    printf '%s' "$(string upper -- "$argv[1]")"
end
