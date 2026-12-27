# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-network.ps1
# @description PowerShell 7 port of the network helpers (functions/network.zsh
#              and home/dot_config/fish/functions/*.fish): TCP probes, port
#              checks, DNS lookups, HTTP debugging and socket listings.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/network.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_NETWORK_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_NETWORK_LOADED = $true

# ── Connection testing ──────────────────────────────────────────────────────

# Probe a TCP port using nc when available, else python3 sockets.
# Returns $true when the port is reachable.
function _dotfiles_tcp_probe {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$HostName,
        [Parameter(Position = 1)]
        [string]$Port,
        [Parameter(Position = 2)]
        [string]$Timeout = '5'
    )

    if ([string]::IsNullOrWhiteSpace($HostName) -or [string]::IsNullOrWhiteSpace($Port)) {
        Write-Error 'usage: _dotfiles_tcp_probe <host> <port> [timeout]'
        return
    }
    if ([string]::IsNullOrWhiteSpace($Timeout)) { $Timeout = '5' }

    $nc = Get-Command nc -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($nc) {
        & $nc.Source -z -w $Timeout $HostName $Port *> $null
        return ($LASTEXITCODE -eq 0)
    }

    $python = Get-Command python3 -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($python) {
        $probe = @'
import socket
import sys

host, port, timeout = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])
try:
    with socket.create_connection((host, port), timeout=timeout):
        pass
except (OSError, ValueError):
    sys.exit(1)
'@
        & $python.Source -c $probe $HostName $Port $Timeout *> $null
        return ($LASTEXITCODE -eq 0)
    }

    Write-Error 'TCP probe requires nc or python3'
    return $false
}

# Test TCP connectivity to a host and port. Returns $true on success.
function port_check {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$HostName,
        [Parameter(Position = 1)]
        [string]$Port,
        [Parameter(Position = 2)]
        [string]$Timeout = '5'
    )

    if ([string]::IsNullOrWhiteSpace($HostName) -or [string]::IsNullOrWhiteSpace($Port)) {
        Write-Error 'usage: port_check <host> <port> [timeout]'
        return
    }
    if ([string]::IsNullOrWhiteSpace($Timeout)) { $Timeout = '5' }

    if (_dotfiles_tcp_probe $HostName $Port $Timeout) {
        Write-Host "  ✅ ${HostName}:${Port} is reachable"
        return $true
    }

    Write-Host "  ❌ ${HostName}:${Port} is unreachable"
    return $false
}

# Check connectivity to common services.
function net_check {
    [CmdletBinding()]
    param()

    Write-Host ''
    Write-Host '  🌐 Connectivity Check'
    Write-Host '  ─────────────────────────────────'

    $services = [ordered]@{
        DNS    = '8.8.8.8:53'
        HTTP   = 'google.com:80'
        HTTPS  = 'google.com:443'
        GitHub = 'github.com:443'
    }

    foreach ($name in $services.Keys) {
        $hostName, $port = $services[$name] -split ':', 2
        Write-Host ("  {0,-10} " -f $name) -NoNewline
        if (_dotfiles_tcp_probe $hostName $port 5) {
            Write-Host '✅ OK'
        } else {
            Write-Host '❌ FAIL'
        }
    }

    Write-Host '  ─────────────────────────────────'
    Write-Host ''
}

# ── DNS utilities ───────────────────────────────────────────────────────────

# Show DNS records for a domain (all common record types when none is given).
function dns {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Domain,
        [Parameter(Position = 1)]
        [string]$RecordType
    )

    if ([string]::IsNullOrWhiteSpace($Domain)) {
        Write-Error 'usage: dns <domain> [record-type]'
        return
    }

    $dig = Get-Command dig -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $nslookup = Get-Command nslookup -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1

    if (-not [string]::IsNullOrWhiteSpace($RecordType)) {
        if ($dig) {
            & $dig.Source +short $Domain $RecordType 2>$null
            if ($LASTEXITCODE -eq 0) { return }
        }
        if ($nslookup) {
            & $nslookup.Source "-type=$RecordType" $Domain 2>$null
            return
        }
        return
    }

    Write-Output ''
    Write-Output "  🔍 DNS Records: $Domain"
    Write-Output ''
    if ($dig) {
        foreach ($type in @('A', 'AAAA', 'CNAME', 'MX', 'NS', 'TXT')) {
            $result = @(& $dig.Source +short $Domain $type 2>$null)
            if ($result.Count -gt 0 -and -not [string]::IsNullOrWhiteSpace(($result -join ''))) {
                Write-Output ("  {0,-6} {1}" -f $type, ($result -join "`n"))
            }
        }
    }
    Write-Output ''
}

# ── HTTP utilities ──────────────────────────────────────────────────────────

# Show HTTP response headers for a URL.
function http_headers {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Url
    )

    if ([string]::IsNullOrWhiteSpace($Url)) {
        Write-Error 'usage: http_headers <url>'
        return
    }

    $curl = Get-Command curl -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $curl) {
        Write-Error 'http_headers: curl is required.'
        return
    }

    $nullDevice = if ($IsWindows) { 'NUL' } else { '/dev/null' }

    & $curl.Source -sSI -o $nullDevice -w '%{http_code}' $Url 2>$null
    Write-Output ''
    $headers = @(& $curl.Source -sSI $Url 2>$null)

    $bat = Get-Command bat -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($bat) {
        $headers | & $bat.Source --language http --plain
    } else {
        $headers
    }
}

# Measure HTTP response time for a URL.
function http_time {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Url
    )

    if ([string]::IsNullOrWhiteSpace($Url)) {
        Write-Error 'usage: http_time <url>'
        return
    }

    $curl = Get-Command curl -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $curl) {
        Write-Error 'http_time: curl is required.'
        return
    }

    $nullDevice = if ($IsWindows) { 'NUL' } else { '/dev/null' }

    Write-Output ''
    Write-Output "  ⏱  HTTP Timing: $Url"
    Write-Output '  ─────────────────────────────────'

    $format = @(
        '  DNS:       %{time_namelookup}s'
        '  Connect:   %{time_connect}s'
        '  TLS:       %{time_appconnect}s'
        '  Start:     %{time_starttransfer}s'
        '  Total:     %{time_total}s'
        '  Status:    %{http_code}'
        '  Size:      %{size_download} bytes'
    ) -join "`n"
    $format += "`n"

    & $curl.Source -sS -o $nullDevice -w $format $Url

    Write-Output '  ─────────────────────────────────'
    Write-Output ''
}

# ── Port & process listings ─────────────────────────────────────────────────

# Show which process is listening on a given port.
function whois_port {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Port
    )

    if ([string]::IsNullOrWhiteSpace($Port)) {
        Write-Error 'usage: whois_port <port>'
        return
    }

    if ($IsMacOS) {
        $lsof = Get-Command lsof -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($lsof) {
            & $lsof.Source -i ":$Port" -P -n 2>$null | Select-Object -First 10
        }
        return
    }

    if ($IsWindows) {
        $connections = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
        if ($connections) {
            $connections | Select-Object LocalAddress, LocalPort, State, OwningProcess,
                @{ Name = 'Process'; Expression = { (Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName } }
        }
        return
    }

    $ss = Get-Command ss -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($ss) {
        & $ss.Source -tulpn 2>$null | Where-Object { $_ -like "*:$Port*" }
        return
    }

    $netstat = Get-Command netstat -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($netstat) {
        & $netstat.Source -tulpn 2>$null | Where-Object { $_ -like "*:$Port*" }
    }
}

# List all listening ports with associated processes.
function listening {
    [CmdletBinding()]
    param()

    Write-Output ''
    Write-Output '  🔌 Listening Ports'
    Write-Output ''

    if ($IsMacOS) {
        $lsof = Get-Command lsof -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($lsof) {
            $lines = @(& $lsof.Source -iTCP -sTCP:LISTEN -P -n 2>$null)
            for ($i = 0; $i -lt $lines.Count; $i++) {
                if ($i -eq 0 -or -not [string]::IsNullOrWhiteSpace($lines[$i])) {
                    $fields = @($lines[$i] -split '\s+')
                    if ($fields.Count -ge 9) {
                        Write-Output ("  {0,-15} {1,-8} {2}" -f $fields[0], $fields[8], $fields[1])
                    }
                }
            }
        }
    } elseif ($IsLinux) {
        $ss = Get-Command ss -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($ss) {
            $lines = @(& $ss.Source -tulpn 2>$null)
            for ($i = 0; $i -lt $lines.Count; $i++) {
                if ($i -eq 0 -or $lines[$i] -match 'LISTEN') {
                    Write-Output "  $($lines[$i])"
                }
            }
        }
    } elseif ($IsWindows) {
        $listeners = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Sort-Object LocalPort
        if ($listeners) {
            $listeners | Select-Object LocalAddress, LocalPort, OwningProcess,
                @{ Name = 'Process'; Expression = { (Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName } } |
                Format-Table -AutoSize | Out-String -Width 200
        }
    }

    Write-Output ''
}

# Show an active network connection summary.
function net_connections {
    [CmdletBinding()]
    param()

    Write-Output ''
    Write-Output '  🔗 Active Connections'
    Write-Output ''

    if ($IsWindows) {
        Get-NetTCPConnection -ErrorAction SilentlyContinue |
            Group-Object State |
            Sort-Object Name |
            ForEach-Object { Write-Output ("  {0,-15} {1}" -f $_.Name, $_.Count) }
        Write-Output ''
        return
    }

    if ($IsLinux) {
        $ss = Get-Command ss -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($ss) {
            & $ss.Source -s 2>$null
            Write-Output ''
            return
        }
    }

    $netstat = Get-Command netstat -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($netstat) {
        $counts = @{}
        foreach ($line in @(& $netstat.Source -an 2>$null)) {
            if ($line -match '^tcp') {
                $fields = @($line.Trim() -split '\s+')
                if ($fields.Count -ge 6) {
                    $state = $fields[5]
                    $counts[$state] = 1 + [int]$counts[$state]
                }
            }
        }
        foreach ($state in ($counts.Keys | Sort-Object)) {
            Write-Output ("  {0,-15} {1}" -f $state, $counts[$state])
        }
    }

    Write-Output ''
}
