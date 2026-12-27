# @file        home/dot_config/fish/functions/fish-update-config.fish
# @description Quick fish-update with the config scope.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function fish-update-config --description 'fish-update config'
    fish-update config $argv
end
