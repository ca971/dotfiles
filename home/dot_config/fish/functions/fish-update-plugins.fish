# @file        home/dot_config/fish/functions/fish-update-plugins.fish
# @description Quick fish-update with the plugins scope.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function fish-update-plugins --description 'fish-update plugins'
    fish-update plugins $argv
end
