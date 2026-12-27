# @file        home/dot_config/fish/functions/path_audit.fish
# @description Compatibility wrapper for the shared pathshow command.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function path_audit --description 'Compatibility wrapper for the shared pathshow command'
    command pathshow $argv
end
