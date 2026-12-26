# @file        home/dot_config/fish/functions/_remote_tmux_connect.fish
# @description Validate and connect to a remote tmux session over ssh or mosh.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function _remote_tmux_connect --description 'Validate and connect to a remote tmux session'
    set -l proto $argv[1]
    set -l host $argv[2]
    set -l session $argv[3]

    if test -z "$host"; or string match -q -- '-*' "$host"
        echo "remote: invalid host: $host" >&2
        return 2
    end
    if not string match -qr '^[A-Za-z0-9._-]+$' -- "$session"
        echo "remote: invalid session name: $session" >&2
        return 2
    end

    if test -n "$TMUX"; and test -n "$TMUX_PANE"
        command tmux select-pane -t "$TMUX_PANE" -T "$proto $host" 2>/dev/null
    end

    if test "$proto" = ssh
        command ssh -t "$host" "tmux new-session -A -s '$session'"
    else
        command mosh "$host" -- tmux new-session -A -s "$session"
    end
end
