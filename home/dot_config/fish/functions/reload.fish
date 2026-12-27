# @file        home/dot_config/fish/functions/reload.fish
# @description Reload the current shell (exec $SHELL -l).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function reload --description 'Reload the current shell (exec $SHELL -l)'
    exec $SHELL -l
end
