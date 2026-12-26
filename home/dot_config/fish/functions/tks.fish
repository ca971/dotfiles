# @file        home/dot_config/fish/functions/tks.fish
# @description Save the tmux environment with resurrect, then stop the server.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md, home/dot_config/tmux/CHEATSHEET.md

function tks --description 'Save the tmux environment with resurrect, then stop the server'
    if test (count $argv) -gt 0
        echo 'usage: tks' >&2
        return 2
    end
    if not command tmux list-sessions >/dev/null 2>&1
        echo 'tks: no tmux server' >&2
        return 1
    end
    set -l save (command tmux show-options -gqv @resurrect-save-script-path 2>/dev/null)
    if test -n "$save"; and test -x "$save"
        command tmux run-shell "$save"
    end
    command tmux kill-server
end
