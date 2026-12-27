# @file        home/dot_config/fish/functions/trim.fish
# @description Trim leading and trailing whitespace from a string.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function trim --description 'Trim leading and trailing whitespace from a string'
    printf '%s' "$(string trim -- "$argv[1]")"
end
