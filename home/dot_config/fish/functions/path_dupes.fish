# @file        home/dot_config/fish/functions/path_dupes.fish
# @description Compatibility wrapper for the shared PATH audit.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function path_dupes --description 'Compatibility wrapper for the shared PATH audit'
    command pathshow --check $argv
end
