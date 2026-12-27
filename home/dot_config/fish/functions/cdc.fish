# @file        home/dot_config/fish/functions/cdc.fish
# @description cd to the XDG config directory.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function cdc --description 'cd to the XDG config directory'
    set -l dir $XDG_CONFIG_HOME
    test -n "$dir"; or set dir $HOME/.config
    cd $dir
end
