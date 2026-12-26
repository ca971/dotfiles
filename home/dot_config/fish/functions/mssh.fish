# @file        home/dot_config/fish/functions/mssh.fish
# @description Connect over Mosh and attach/create the remote tmux session.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function mssh --description 'Connect over Mosh and attach/create the remote tmux session'
    if test (count $argv) -lt 1; or test (count $argv) -gt 2
        echo 'usage: mssh <host> [session]' >&2
        return 2
    end
    set -l session main
    if test (count $argv) -eq 2
        set session $argv[2]
    end
    _remote_tmux_connect mosh $argv[1] $session
end
