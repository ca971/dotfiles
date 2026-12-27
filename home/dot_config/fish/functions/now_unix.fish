# @file        home/dot_config/fish/functions/now_unix.fish
# @description Get the current Unix timestamp (seconds).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function now_unix --description 'Get the current Unix timestamp (seconds)'
    command date '+%s'
end
