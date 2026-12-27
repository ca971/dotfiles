# @file        home/dot_config/fish/functions/http_time.fish
# @description Measure HTTP response time for a URL.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function http_time --description 'Measure HTTP response time for a URL'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: http_time <url>' >&2
        return 2
    end
    set -l url $argv[1]

    printf '\n  ⏱  HTTP Timing: %s\n' "$url"
    printf '  ─────────────────────────────────\n'

    command curl -sSo /dev/null -w '  DNS:       %{time_namelookup}s\n  Connect:   %{time_connect}s\n  TLS:       %{time_appconnect}s\n  Start:     %{time_starttransfer}s\n  Total:     %{time_total}s\n  Status:    %{http_code}\n  Size:      %{size_download} bytes\n' "$url"

    printf '  ─────────────────────────────────\n\n'
end
