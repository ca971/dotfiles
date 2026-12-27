# @file        home/dot_config/fish/functions/lnk.fish
# @description List symlinks.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function lnk --description 'List symlinks'
    eza --icons=auto --color=auto -la --header --time-style=relative $argv | rg '\->'
end
