# @file        home/dot_config/fish/functions/_dotfiles_tcp_probe.fish
# @description Probe a TCP port using nc when available, else python3 sockets.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function _dotfiles_tcp_probe --description 'Probe a TCP port using nc when available, else python3 sockets'
    set -l host $argv[1]
    set -l port $argv[2]
    set -l timeout $argv[3]
    test -n "$timeout"; or set timeout 5

    if type -q nc
        command nc -z -w "$timeout" "$host" "$port" >/dev/null 2>&1
        return $status
    end

    if type -q python3
        command python3 -c '
import socket
import sys

host, port, timeout = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])
try:
    with socket.create_connection((host, port), timeout=timeout):
        pass
except (OSError, ValueError):
    sys.exit(1)
' "$host" "$port" "$timeout"
        return $status
    end

    echo 'TCP probe requires nc or python3' >&2
    return 1
end
