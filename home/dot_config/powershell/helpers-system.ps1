# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-system.ps1
# @description PowerShell 7 port of the system helpers (functions/system.zsh
#              and home/dot_config/fish/functions/*.fish): process lookup and
#              killing, system overview, PATH audits, cache cleanup and an
#              environment summary.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/system.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_SYSTEM_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_SYSTEM_LOADED = $true

# ── Process management ──────────────────────────────────────────────────────

# Find processes by name or command line (case-insensitive regex).
function psfind {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Pattern
    )

    if ([string]::IsNullOrWhiteSpace($Pattern)) {
        Write-Error 'usage: psfind <pattern>'
        return
    }

    $ps = Get-Command ps -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($ps) {
        $lines = @(& $ps.Source aux 2>$null)
        if ($lines.Count -gt 0) { Write-Output $lines[0] }
        $lines | Select-Object -Skip 1 | Where-Object { $_ -notmatch 'grep' -and $_ -match $Pattern }
        return
    }

    Get-Process | Where-Object { $_.ProcessName -match $Pattern -or ($_.Path -and $_.Path -match $Pattern) } |
        Select-Object Id, ProcessName, Path
}

# Kill processes by name (asks for confirmation first).
function pskill {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Pattern,
        [Parameter(Position = 1)]
        [string]$Signal = '15'
    )

    if ([string]::IsNullOrWhiteSpace($Pattern)) {
        Write-Error 'usage: pskill <pattern> [signal]'
        return
    }
    if ([string]::IsNullOrWhiteSpace($Signal)) { $Signal = '15' }

    $pgrep = Get-Command pgrep -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($pgrep) {
        $pids = @(& $pgrep.Source -if -- $Pattern 2>$null | ForEach-Object { [int]$_ } | Where-Object { $_ -gt 0 })
    } else {
        $pids = @(Get-Process | Where-Object { $_.ProcessName -match $Pattern } | Select-Object -ExpandProperty Id)
    }

    if ($pids.Count -eq 0) {
        Write-Output "No processes matching: $Pattern"
        return
    }

    Write-Output "  Processes matching '$Pattern':"
    Write-Output ''
    $ps = Get-Command ps -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($ps) {
        & $ps.Source -p ($pids -join ',') -o 'pid,user,%cpu,%mem,comm' 2>$null
    } else {
        $pids | ForEach-Object { Get-Process -Id $_ -ErrorAction SilentlyContinue } |
            Select-Object Id, ProcessName
    }

    if (-not (confirm "`nKill these processes (signal $Signal)?")) { return }

    $kill = Get-Command kill -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($kill) {
        & $kill.Source "-$Signal" @pids
    } else {
        $pids | ForEach-Object { Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue }
    }
    Write-Output "Sent signal $Signal to matching processes"
}

# Show the top resource-consuming processes. SortBy is "cpu" or "mem".
function procs {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$SortBy = 'cpu',
        [Parameter(Position = 1)]
        [string]$Count = '15'
    )

    if ([string]::IsNullOrWhiteSpace($SortBy)) { $SortBy = 'cpu' }
    if ([string]::IsNullOrWhiteSpace($Count)) { $Count = '15' }
    if ($Count -notmatch '^\d+$') {
        Write-Error 'usage: procs [cpu|mem] [count]'
        return
    }
    $limit = [int]$Count

    $ps = Get-Command ps -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1

    switch ($SortBy.ToLowerInvariant()) {
        'cpu' {
            Write-Output ''
            Write-Output "  🔥 Top $limit Processes by CPU"
            Write-Output ''
            if ($ps) {
                if ($IsMacOS) {
                    & $ps.Source aux -r 2>$null | Select-Object -First ($limit + 1)
                } else {
                    & $ps.Source aux '--sort=-%cpu' 2>$null | Select-Object -First ($limit + 1)
                }
            } else {
                Get-Process | Sort-Object -Property CPU -Descending | Select-Object -First $limit |
                    Select-Object Id, ProcessName,
                        @{ Name = 'CPU(s)'; Expression = { [math]::Round([double]$_.CPU, 1) } },
                        @{ Name = 'MemoryMB'; Expression = { [math]::Round($_.WorkingSet64 / 1MB, 1) } }
            }
        }
        'mem' {
            Write-Output ''
            Write-Output "  💾 Top $limit Processes by Memory"
            Write-Output ''
            if ($ps) {
                if ($IsMacOS) {
                    & $ps.Source aux -m 2>$null | Select-Object -First ($limit + 1)
                } else {
                    & $ps.Source aux '--sort=-%mem' 2>$null | Select-Object -First ($limit + 1)
                }
            } else {
                Get-Process | Sort-Object -Property WorkingSet64 -Descending | Select-Object -First $limit |
                    Select-Object Id, ProcessName,
                        @{ Name = 'CPU(s)'; Expression = { [math]::Round([double]$_.CPU, 1) } },
                        @{ Name = 'MemoryMB'; Expression = { [math]::Round($_.WorkingSet64 / 1MB, 1) } }
            }
        }
        default {
            Write-Error "Sort by 'cpu' or 'mem'"
            return
        }
    }

    Write-Output ''
}

# ── System information ──────────────────────────────────────────────────────

# Show a comprehensive system overview.
function overview {
    [CmdletBinding()]
    param()

    Write-Output ''
    Write-Output '  🖥  System Overview'
    Write-Output '  ═══════════════════════════════════'
    Write-Output ''
    Write-Output '  ── OS & Kernel ──'

    $fastfetch = Get-Command fastfetch -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($fastfetch) {
        & $fastfetch.Source --structure 'OS:Kernel:Uptime' --logo none 2>$null
    } else {
        $uname = Get-Command uname -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($uname) {
            $os = ((& $uname.Source -srm 2>$null) -join ' ')
        } else {
            $os = [System.Runtime.InteropServices.RuntimeInformation]::OSDescription
        }
        Write-Output "  OS:      $os"

        $uptimeCommand = Get-Command uptime -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        $uptime = ''
        if ($uptimeCommand) {
            $uptime = ((& $uptimeCommand.Source -p 2>$null) -join ' ').Trim()
            if ([string]::IsNullOrWhiteSpace($uptime)) {
                $raw = ((& $uptimeCommand.Source 2>$null) -join ' ')
                if ($raw -match '\bup\s+(.+)$') {
                    $uptime = (@($Matches[1] -split ',' | Select-Object -First 2 | ForEach-Object { $_.Trim() })) -join ' '
                }
            }
        }
        Write-Output "  Uptime:  $uptime"
    }

    $platform = 'unknown'
    $distro = 'unknown'
    if ($IsMacOS) {
        $platform = 'darwin'
        $distro = 'macos'
    } elseif ($IsLinux) {
        $platform = 'linux'
        if ((Test-Path -LiteralPath '/proc/version') -and
            (Get-Content -Raw -LiteralPath '/proc/version' -ErrorAction SilentlyContinue) -match 'microsoft|wsl') {
            $platform = 'wsl'
        }
        if (Test-Path -LiteralPath '/etc/os-release') {
            foreach ($line in Get-Content -LiteralPath '/etc/os-release' -ErrorAction SilentlyContinue) {
                if ($line -match '^ID=(.*)$') {
                    $distro = $Matches[1].Trim().Trim('"').ToLowerInvariant()
                    break
                }
            }
        } elseif (Get-Command lsb_release -CommandType Application -ErrorAction SilentlyContinue) {
            $distro = ((& lsb_release -si 2>$null) -join ' ').Trim().ToLowerInvariant()
        } elseif (Test-Path -LiteralPath '/etc/arch-release') {
            $distro = 'arch'
        } elseif (Test-Path -LiteralPath '/etc/debian_version') {
            $distro = 'debian'
        } elseif (Test-Path -LiteralPath '/etc/fedora-release') {
            $distro = 'fedora'
        } elseif (Test-Path -LiteralPath '/etc/redhat-release') {
            $distro = 'rhel'
        }
        if ([string]::IsNullOrWhiteSpace($distro)) { $distro = 'unknown' }
    } elseif ($IsWindows) {
        $platform = 'windows'
        $distro = 'windows'
    }

    $terminal = 'unknown'
    if ($env:GHOSTTY_RESOURCES_DIR) {
        $terminal = 'ghostty'
    } elseif ($env:WEZTERM_EXECUTABLE -or $env:TERM_PROGRAM -eq 'WezTerm') {
        $terminal = 'wezterm'
    } elseif ($env:TERM -eq 'xterm-kitty' -or $env:KITTY_PID) {
        $terminal = 'kitty'
    } elseif ($env:TERM_PROGRAM -eq 'iTerm.app') {
        $terminal = 'iterm'
    } elseif ($env:ALACRITTY_SOCKET -or $env:TERM_PROGRAM -eq 'Alacritty') {
        $terminal = 'alacritty'
    } elseif ($env:TERM_PROGRAM -eq 'Apple_Terminal') {
        $terminal = 'apple-terminal'
    } elseif ($env:TERM_PROGRAM -eq 'vscode' -or $env:VSCODE_INJECTION) {
        $terminal = 'vscode'
    } elseif ($env:WT_SESSION) {
        $terminal = 'windows-terminal'
    } elseif ($env:TERM_PROGRAM -eq 'tmux' -or $env:TMUX) {
        $terminal = 'tmux'
    } elseif ($env:TERM_PROGRAM) {
        $terminal = $env:TERM_PROGRAM.ToLowerInvariant()
    }

    $shellPath = ''
    try { $shellPath = (Get-Process -Id $PID).Path } catch { }
    if ([string]::IsNullOrWhiteSpace($shellPath)) { $shellPath = $env:SHELL }
    $shellName = if ($shellPath) { Split-Path -Leaf $shellPath } else { 'pwsh' }

    Write-Output ''
    Write-Output '  ── Shell & Terminal ──'
    Write-Output "  Shell:     $shellName ($($PSVersionTable.PSVersion))"
    Write-Output "  Terminal:  $terminal"
    Write-Output "  Platform:  $platform ($distro)"

    $hasTop = (Get-Command btop -ErrorAction SilentlyContinue) -or (Get-Command top -ErrorAction SilentlyContinue)
    if ($hasTop) {
        Write-Output ''
        Write-Output '  ── Resources ──'
        if ($IsMacOS) {
            $sysctl = Get-Command sysctl -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($sysctl) {
                $cores = (& $sysctl.Source -n hw.ncpu 2>$null | Select-Object -First 1)
                $memBytes = (& $sysctl.Source -n hw.memsize 2>$null | Select-Object -First 1)
                Write-Output "  CPU:     $cores cores"
                if ($memBytes) {
                    Write-Output "  Memory:  $([math]::Floor([double]$memBytes / 1073741824)) GB"
                }
            }
        } elseif ($IsLinux) {
            $nproc = Get-Command nproc -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            $cores = if ($nproc) { (& $nproc.Source 2>$null | Select-Object -First 1) } else { 'N/A' }
            Write-Output "  CPU:     $cores cores"
            $free = Get-Command free -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($free) {
                $memLine = @(& $free.Source -h 2>$null) | Where-Object { $_ -match '^Mem:' } | Select-Object -First 1
                if ($memLine) {
                    $fields = @($memLine -split '\s+')
                    if ($fields.Count -ge 3) { Write-Output "  Memory:  $($fields[2])/$($fields[1])" }
                }
            }
        } elseif ($IsWindows) {
            Write-Output "  CPU:     $([Environment]::ProcessorCount) cores"
            try {
                $osInfo = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
                Write-Output "  Memory:  $([math]::Floor($osInfo.TotalVisibleMemorySize / 1MB)) GB"
            } catch { }
        }
    }

    Write-Output ''
    Write-Output '  ═══════════════════════════════════'
    Write-Output ''
}

# ── PATH management ─────────────────────────────────────────────────────────

# Compatibility wrapper for the shared pathshow command.
function path_audit {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
        [string[]]$Arguments
    )

    $pathshow = Get-Command pathshow -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $pathshow) {
        Write-Error 'path_audit: pathshow is not installed.'
        return
    }
    if ($Arguments -and $Arguments.Count -gt 0) {
        & $pathshow.Source @Arguments
    } else {
        & $pathshow.Source
    }
}

# Compatibility wrapper for the shared PATH duplicate audit.
function path_dupes {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
        [string[]]$Arguments
    )

    $pathshow = Get-Command pathshow -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $pathshow) {
        Write-Error 'path_dupes: pathshow is not installed.'
        return
    }
    if ($Arguments -and $Arguments.Count -gt 0) {
        & $pathshow.Source --check @Arguments
    } else {
        & $pathshow.Source --check
    }
}

# ── Cleanup & maintenance ───────────────────────────────────────────────────

# Clean common cache directories to free disk space (asks first).
function cache_clean {
    [CmdletBinding()]
    param()

    Write-Output ''
    Write-Output '  🧹 Cache Cleanup'
    Write-Output ''

    $xdgCache = if ($env:XDG_CACHE_HOME) { $env:XDG_CACHE_HOME } else { Join-Path $HOME '.cache' }
    $zshCache = if ($env:ZSH_CACHE_DIR) { $env:ZSH_CACHE_DIR } else { Join-Path $xdgCache 'zsh' }
    $cargoHome = if ($env:CARGO_HOME) { $env:CARGO_HOME } else { Join-Path $HOME '.cargo' }
    $goMod = if ($env:GOMODCACHE) { $env:GOMODCACHE } else { Join-Path $xdgCache 'go/mod' }
    $miseCache = if ($env:MISE_CACHE_DIR) { $env:MISE_CACHE_DIR } else { Join-Path $xdgCache 'mise' }

    $names = @('ZSH', 'pip', 'npm', 'cargo', 'go', 'mise')
    $paths = @($zshCache, (Join-Path $xdgCache 'pip'), (Join-Path $xdgCache 'npm'),
        (Join-Path $cargoHome 'registry'), $goMod, $miseCache)

    $du = Get-Command du -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1

    for ($i = 0; $i -lt $names.Count; $i++) {
        $path = $paths[$i]
        if ($path -and (Test-Path -LiteralPath $path -PathType Container)) {
            $size = ''
            if ($du) {
                $duLine = (& $du.Source -sh $path 2>$null | Select-Object -First 1)
                if ($duLine) { $size = @($duLine.Trim() -split '\s+')[0] }
            }
            if ([string]::IsNullOrWhiteSpace($size)) {
                $bytes = (Get-ChildItem -LiteralPath $path -Recurse -File -Force -ErrorAction SilentlyContinue |
                    Measure-Object -Property Length -Sum).Sum
                if ($null -eq $bytes) { $bytes = 0 }
                if ($bytes -ge 1GB) {
                    $size = '{0:N1}G' -f ($bytes / 1GB)
                } elseif ($bytes -ge 1MB) {
                    $size = '{0:N1}M' -f ($bytes / 1MB)
                } elseif ($bytes -ge 1KB) {
                    $size = '{0:N1}K' -f ($bytes / 1KB)
                } else {
                    $size = "${bytes}B"
                }
            }
            Write-Output ("  {0,-12} {1,8}  {2}" -f $names[$i], $size, $path)
        }
    }

    if (confirm "`nClean these caches?") {
        for ($i = 0; $i -lt $names.Count; $i++) {
            $path = $paths[$i]
            if (-not $path -or -not (Test-Path -LiteralPath $path -PathType Container)) { continue }
            $full = [System.IO.Path]::GetFullPath($path)
            $root = [System.IO.Path]::GetPathRoot($full)
            if ($full.TrimEnd('/', '\') -eq $root.TrimEnd('/', '\')) { continue }
            Get-ChildItem -LiteralPath $full -Force -ErrorAction SilentlyContinue |
                Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
            Write-Output "  ✅ Cleaned: $($names[$i])"
        }
    }
    Write-Output ''
}

# Show a shell startup environment summary (for debugging).
function env_summary {
    [CmdletBinding()]
    param()

    $user = if ($env:USER) { $env:USER } else { [Environment]::UserName }

    $pkgManager = 'unknown'
    foreach ($candidate in @('brew', 'nix-env', 'pacman', 'apt', 'dnf', 'zypper', 'apk',
            'xbps-install', 'pkg', 'pkg_add', 'pkgin', 'winget', 'choco', 'scoop')) {
        if (Get-Command $candidate -ErrorAction SilentlyContinue) {
            $pkgManager = $candidate
            break
        }
    }

    Write-Output ''
    Write-Output '  🔧 Environment Summary'
    Write-Output '  ─────────────────────────────────'
    Write-Output ("  PROFILE:   {0}" -f $PROFILE)
    Write-Output ("  EDITOR:    {0}" -f $env:EDITOR)
    Write-Output ("  PAGER:     {0}" -f $env:PAGER)
    Write-Output ("  SHELL:     {0}" -f $env:SHELL)
    Write-Output ("  TERM:      {0}" -f $env:TERM)
    Write-Output ("  LANG:      {0}" -f $env:LANG)
    Write-Output ("  HOME:      {0}" -f $HOME)
    Write-Output ("  USER:      {0}" -f $user)
    Write-Output ("  PKG_MGR:   {0}" -f $pkgManager)
    Write-Output '  ─────────────────────────────────'
    Write-Output ''
}
