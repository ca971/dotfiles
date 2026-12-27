# @file        home/dot_config/fish/functions/strlen.fish
# @description Count the number of characters in a string (UTF-8 aware).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function strlen --description 'Count the number of characters in a string (UTF-8 aware)'
    printf '%d' (string length -- "$argv[1]")
end
