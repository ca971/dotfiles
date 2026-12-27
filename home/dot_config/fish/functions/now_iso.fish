# @file        home/dot_config/fish/functions/now_iso.fish
# @description Get the current ISO 8601 timestamp.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function now_iso --description 'Get the current ISO 8601 timestamp'
    command date '+%Y-%m-%dT%H:%M:%S%z'
end
