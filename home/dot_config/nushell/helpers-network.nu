# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/helpers-network.nu
# @description Nushell port of the network helpers (functions/network.zsh and
#              home/dot_config/fish/functions/*.fish): TCP probes, port
#              checks, DNS lookups, HTTP debugging and socket listings.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/network.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

# ── Connection testing ──────────────────────────────────────────────────────

# Probe a TCP port using nc when available, else python3 sockets.
# Returns true when the port is reachable.
def _dotfiles_tcp_probe [host?: any, port?: any, timeout?: any] {
    let host = ($host | default "" | into string)
    let port = ($port | default "" | into string)
    let timeout_raw = ($timeout | default "" | into string)
    if (($host | is-empty) or ($port | is-empty)) {
        error make {msg: "usage: _dotfiles_tcp_probe <host> <port> [timeout]"}
    }
    let timeout = if ($timeout_raw | is-empty) { "5" } else { $timeout_raw }

    if (which nc | is-not-empty) {
        let res = (^nc -z -w $timeout $host $port | complete)
        return ($res.exit_code == 0)
    }

    if (which python3 | is-not-empty) {
        let script = ([
            "import socket"
            "import sys"
            ""
            "host, port, timeout = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])"
            "try:"
            "    with socket.create_connection((host, port), timeout=timeout):"
            "        pass"
            "except (OSError, ValueError):"
            "    sys.exit(1)"
        ] | str join (char nl))
        let res = (^python3 -c $script $host $port $timeout | complete)
        return ($res.exit_code == 0)
    }

    print -e "TCP probe requires nc or python3"
    false
}

# Test TCP connectivity to a host and port. Returns true on success.
def port_check [host?: any, port?: any, timeout?: any] {
    let host = ($host | default "" | into string)
    let port = ($port | default "" | into string)
    let timeout_raw = ($timeout | default "" | into string)
    if (($host | is-empty) or ($port | is-empty)) {
        error make {msg: "usage: port_check <host> <port> [timeout]"}
    }
    let timeout = if ($timeout_raw | is-empty) { "5" } else { $timeout_raw }

    if (_dotfiles_tcp_probe $host $port $timeout) {
        print $"  ✅ ($host):($port) is reachable"
        true
    } else {
        print $"  ❌ ($host):($port) is unreachable"
        false
    }
}

# Check connectivity to common services.
def net_check [] {
    print ""
    print "  🌐 Connectivity Check"
    print "  ─────────────────────────────────"

    let services = [
        {name: "DNS", host: "8.8.8.8", port: "53"}
        {name: "HTTP", host: "google.com", port: "80"}
        {name: "HTTPS", host: "google.com", port: "443"}
        {name: "GitHub", host: "github.com", port: "443"}
    ]

    for svc in $services {
        let label = ($svc.name | fill -w 10)
        print -n $"  ($label) "
        if (_dotfiles_tcp_probe $svc.host $svc.port "5") {
            print "✅ OK"
        } else {
            print "❌ FAIL"
        }
    }

    print "  ─────────────────────────────────"
    print ""
}

# ── DNS utilities ───────────────────────────────────────────────────────────

# Show DNS records for a domain (all common record types when none is given).
def dns [domain?: any, rtype?: any] {
    let domain = ($domain | default "" | into string)
    let rtype = ($rtype | default "" | into string)
    if ($domain | is-empty) {
        error make {msg: "usage: dns <domain> [record-type]"}
    }

    if ($rtype | is-not-empty) {
        if (which dig | is-not-empty) {
            let res = (^dig +short $domain $rtype | complete)
            if ($res.stdout | is-not-empty) { print -n $res.stdout }
            if $res.exit_code == 0 { return }
        }
        if (which nslookup | is-not-empty) {
            let res = (^nslookup $"-type=($rtype)" $domain | complete)
            if ($res.stdout | is-not-empty) { print -n $res.stdout }
        }
        return
    }

    print ""
    print $"  🔍 DNS Records: ($domain)"
    print ""
    if (which dig | is-not-empty) {
        for t in [A AAAA CNAME MX NS TXT] {
            let res = (^dig +short $domain $t | complete)
            let out = ($res.stdout | str trim)
            if ($out | is-not-empty) {
                let label = ($t | fill -w 6)
                print $"  ($label) ($out)"
            }
        }
    }
    print ""
}

# ── HTTP utilities ──────────────────────────────────────────────────────────

# Show HTTP response headers for a URL.
def http_headers [url?: any] {
    let url = ($url | default "" | into string)
    if ($url | is-empty) {
        error make {msg: "usage: http_headers <url>"}
    }
    if (which curl | is-empty) {
        error make {msg: "http_headers: curl is required."}
    }

    let status = (^curl -sSI -o /dev/null -w "%{http_code}" $url | complete)
    print -n $status.stdout
    print ""
    let headers = (^curl -sSI $url | complete)
    if (which bat | is-not-empty) {
        $headers.stdout | ^bat --language http --plain
    } else {
        print -n $headers.stdout
    }
}

# Measure HTTP response time for a URL.
def http_time [url?: any] {
    let url = ($url | default "" | into string)
    if ($url | is-empty) {
        error make {msg: "usage: http_time <url>"}
    }
    if (which curl | is-empty) {
        error make {msg: "http_time: curl is required."}
    }

    print ""
    print $"  ⏱  HTTP Timing: ($url)"
    print "  ─────────────────────────────────"

    let fmt = "  DNS:       %{time_namelookup}s\n  Connect:   %{time_connect}s\n  TLS:       %{time_appconnect}s\n  Start:     %{time_starttransfer}s\n  Total:     %{time_total}s\n  Status:    %{http_code}\n  Size:      %{size_download} bytes\n"
    let res = (^curl -sSo /dev/null -w $fmt $url | complete)
    if ($res.stdout | is-not-empty) { print -n $res.stdout }
    if ($res.stderr | is-not-empty) { print -e -n $res.stderr }

    print "  ─────────────────────────────────"
    print ""
}

# ── Port & process listings ─────────────────────────────────────────────────

# Show which process is listening on a given port.
def whois_port [port?: any] {
    let port = ($port | default "" | into string)
    if ($port | is-empty) {
        error make {msg: "usage: whois_port <port>"}
    }

    if $nu.os-info.name == "macos" {
        if (which lsof | is-empty) { return }
        let res = (^lsof -i $":($port)" -P -n | complete)
        let lines = ($res.stdout | lines | first 10)
        if ($lines | is-not-empty) {
            print ($lines | str join (char nl))
        }
        return
    }

    let needle = $":($port)"
    if (which ss | is-not-empty) {
        let res = (^ss -tulpn | complete)
        let hits = ($res.stdout | lines | where {|l| $l | str contains $needle })
        if ($hits | is-not-empty) {
            print ($hits | str join (char nl))
            return
        }
    }
    if (which netstat | is-not-empty) {
        let res = (^netstat -tulpn | complete)
        let hits = ($res.stdout | lines | where {|l| $l | str contains $needle })
        if ($hits | is-not-empty) {
            print ($hits | str join (char nl))
        }
    }
}

# List all listening ports with associated processes.
def listening [] {
    print ""
    print "  🔌 Listening Ports"
    print ""

    if $nu.os-info.name == "macos" {
        if (which lsof | is-not-empty) {
            let res = (^lsof -iTCP -sTCP:LISTEN -P -n | complete)
            let out = ($res.stdout | ^awk 'NR==1 || !/^$/{printf "  %-15s %-8s %s\n", $1, $9, $2}' | complete)
            print -n $out.stdout
        }
    } else if (which ss | is-not-empty) {
        let res = (^ss -tulpn | complete)
        let out = ($res.stdout | ^awk 'NR==1 || /LISTEN/{print "  "$0}' | complete)
        print -n $out.stdout
    }

    print ""
}

# Show an active network connection summary.
def net_connections [] {
    print ""
    print "  🔗 Active Connections"
    print ""

    if $nu.os-info.name == "macos" {
        if (which netstat | is-not-empty) {
            let res = (^netstat -an | complete)
            let out = ($res.stdout | ^awk '/^tcp/{states[$6]++} END {for (s in states) printf "  %-15s %d\n", s, states[s]}' | ^sort | complete)
            print -n $out.stdout
        }
    } else if (which ss | is-not-empty) {
        let res = (^ss -s | complete)
        print -n $res.stdout
    }

    print ""
}
