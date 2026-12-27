# @file        home/dot_config/fish/functions/fish-update-system.fish
# @description Quick fish-update with the system scope.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function fish-update-system --description 'fish-update system'
    fish-update system $argv
end
