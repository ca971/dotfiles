# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-tmux.ps1
# @description PowerShell 7 port of the tmux helpers (functions/tmux.zsh,
#              functions/remote.zsh, functions/navigation.zsh and
#              home/dot_config/fish/functions/*.fish): save/stop tmux, remote
#              SSH/Mosh tmux sessions and project tmuxp layouts.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/tmux.zsh, functions/remote.zsh, functions/navigation.zsh
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_TMUX_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_TMUX_LOADED = $true

# Save the tmux environment with resurrect, then stop the server.
function tks {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
        [string[]]$Rest
    )

    if ($Rest.Count -gt 0) {
        Write-Error 'usage: tks'
        return
    }

    $tmux = Get-Command tmux -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $tmux) {
        Write-Error 'tks: tmux is required.'
        return
    }

    & $tmux.Source list-sessions *> $null
    if ($LASTEXITCODE -ne 0) {
        Write-Error 'tks: no tmux server'
        return
    }

    $save = & $tmux.Source show-options -gqv '@resurrect-save-script-path' 2>$null | Select-Object -First 1
    if (-not [string]::IsNullOrWhiteSpace([string]$save) -and
        (Test-Path -LiteralPath ([string]$save) -PathType Leaf)) {
        $isExecutable = $true
        if (-not $IsWindows) {
            try {
                $mode = [System.IO.File]::GetUnixFileMode([string]$save)
                $executeBits = [System.IO.UnixFileMode]::UserExecute -bor
                    [System.IO.UnixFileMode]::GroupExecute -bor
                    [System.IO.UnixFileMode]::OtherExecute
                $isExecutable = (($mode -band $executeBits) -ne 0)
            } catch {
                $isExecutable = $false
            }
        }
        if ($isExecutable) {
            & $tmux.Source run-shell ([string]$save)
        }
    }

    & $tmux.Source kill-server
}

# SSH to a host and attach/create its remote tmux session.
function tssh {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$HostName,
        [Parameter(Position = 1)]
        [string]$Session = 'main',
        [Parameter(Position = 2, ValueFromRemainingArguments = $true)]
        [string[]]$Rest
    )

    if (-not $PSBoundParameters.ContainsKey('HostName') -or $Rest.Count -gt 0) {
        Write-Error 'usage: tssh <host> [session]'
        return
    }

    _remote_tmux_connect ssh $HostName $Session
}

# Connect over Mosh and attach/create the remote tmux session.
function mssh {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$HostName,
        [Parameter(Position = 1)]
        [string]$Session = 'main',
        [Parameter(Position = 2, ValueFromRemainingArguments = $true)]
        [string[]]$Rest
    )

    if (-not $PSBoundParameters.ContainsKey('HostName') -or $Rest.Count -gt 0) {
        Write-Error 'usage: mssh <host> [session]'
        return
    }

    _remote_tmux_connect mosh $HostName $Session
}

# Validate and connect to a remote tmux session over ssh or mosh.
function _remote_tmux_connect {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Protocol,
        [Parameter(Position = 1)]
        [string]$HostName,
        [Parameter(Position = 2)]
        [string]$Session,
        [Parameter(Position = 3, ValueFromRemainingArguments = $true)]
        [string[]]$Rest
    )

    if ([string]::IsNullOrEmpty($HostName) -or $HostName.StartsWith('-')) {
        Write-Error "remote: invalid host: $HostName"
        return
    }
    if ($Session -notmatch '^[A-Za-z0-9._-]+$') {
        Write-Error "remote: invalid session name: $Session"
        return
    }

    # Label the local tmux pane when invoked from inside tmux.
    if (-not [string]::IsNullOrEmpty($env:TMUX) -and -not [string]::IsNullOrEmpty($env:TMUX_PANE)) {
        $tmux = Get-Command tmux -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($tmux) {
            & $tmux.Source select-pane -t $env:TMUX_PANE -T "$Protocol $HostName" 2>$null | Out-Null
        }
    }

    if ($Protocol -ceq 'ssh') {
        $ssh = Get-Command ssh -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $ssh) {
            Write-Error 'remote: ssh is required.'
            return
        }
        & $ssh.Source -t $HostName "tmux new-session -A -s '$Session'"
    } else {
        $mosh = Get-Command mosh -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $mosh) {
            Write-Error 'remote: mosh is required.'
            return
        }
        & $mosh.Source $HostName '--' 'tmux' 'new-session' '-A' '-s' $Session
    }
}

# Copy the default tmuxp workspace to <project>/.tmuxp.yaml.
function tmuxp-init {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Root,
        [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
        [string[]]$Rest
    )

    $projectRoot = $Root
    if ([string]::IsNullOrWhiteSpace($projectRoot)) {
        $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($git) {
            $top = & $git.Source rev-parse --show-toplevel 2>$null | Select-Object -First 1
            if (-not [string]::IsNullOrWhiteSpace([string]$top)) {
                $projectRoot = [string]$top
            }
        }
        if ([string]::IsNullOrWhiteSpace($projectRoot)) { $projectRoot = (Get-Location).Path }
    }
    $target = Join-Path $projectRoot '.tmuxp.yaml'

    $xdg = $env:XDG_CONFIG_HOME
    if ([string]::IsNullOrWhiteSpace($xdg)) { $xdg = Join-Path $HOME '.config' }
    $template = Join-Path $xdg 'tmux/templates/tmuxp-dev.yaml'

    if (Test-Path -LiteralPath $target) {
        Write-Error "tmuxp layout already exists: $target"
        return
    }
    if (-not (Test-Path -LiteralPath $template -PathType Leaf)) {
        Write-Error "tmuxp template not found: $template"
        return
    }

    try {
        Copy-Item -LiteralPath $template -Destination $target -ErrorAction Stop
        if (-not $IsWindows) {
            try {
                $mode = [System.IO.UnixFileMode]::UserRead -bor [System.IO.UnixFileMode]::UserWrite -bor
                    [System.IO.UnixFileMode]::GroupRead -bor [System.IO.UnixFileMode]::OtherRead
                [System.IO.File]::SetUnixFileMode($target, $mode)
            } catch { }
        }
    } catch {
        Write-Error "tmuxp-init: $($_.Exception.Message)"
        return
    }

    Write-Output "tmuxp layout created: $target"
}

# Save the current tmux session layout to the project's .tmuxp.yaml.
function tmuxp-save {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Root,
        [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
        [string[]]$Rest
    )

    $projectRoot = $Root
    if ([string]::IsNullOrWhiteSpace($projectRoot)) {
        $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($git) {
            $top = & $git.Source rev-parse --show-toplevel 2>$null | Select-Object -First 1
            if (-not [string]::IsNullOrWhiteSpace([string]$top)) {
                $projectRoot = [string]$top
            }
        }
        if ([string]::IsNullOrWhiteSpace($projectRoot)) { $projectRoot = (Get-Location).Path }
    }
    $target = Join-Path $projectRoot '.tmuxp.yaml'

    $tmuxp = Get-Command tmuxp -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $tmuxp) {
        Write-Error 'tmuxp not installed (run: uv tool install tmuxp)'
        return
    }
    $tmux = Get-Command tmux -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $tmux) {
        Write-Error 'tmuxp-save: tmux is required.'
        return
    }

    $session = & $tmux.Source display-message -p '#{session_name}' 2>$null | Select-Object -First 1
    if ([string]::IsNullOrWhiteSpace([string]$session)) {
        Write-Error 'tmuxp-save must be run inside tmux'
        return
    }
    $socket = & $tmux.Source display-message -p '#{socket_path}' 2>$null | Select-Object -First 1

    $backup = $null
    if (Test-Path -LiteralPath $target -PathType Leaf) {
        $backup = "$target.bak"
        try {
            Copy-Item -LiteralPath $target -Destination $backup -Force -ErrorAction Stop
        } catch {
            Write-Error "cannot back up $target"
            return
        }
    }

    $freezeArgs = @('-q', '-y', '--force', '-o', $target)
    if (-not [string]::IsNullOrWhiteSpace([string]$socket)) {
        $freezeArgs += @('-S', [string]$socket)
    }

    & $tmuxp.Source freeze @freezeArgs ([string]$session)
    if ($LASTEXITCODE -ne 0) {
        if ($backup) {
            Move-Item -LiteralPath $backup -Destination $target -Force -ErrorAction SilentlyContinue
        } else {
            Remove-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
        }
        Write-Error 'tmuxp freeze failed; layout not saved'
        return
    }

    if (-not $IsWindows) {
        try {
            $mode = [System.IO.UnixFileMode]::UserRead -bor [System.IO.UnixFileMode]::UserWrite -bor
                [System.IO.UnixFileMode]::GroupRead -bor [System.IO.UnixFileMode]::OtherRead
            [System.IO.File]::SetUnixFileMode($target, $mode)
        } catch { }
    }

    Write-Output "tmuxp layout saved: $target"
}

# Edit the current project's tmuxp layout.
function tmuxp-edit {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Root,
        [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
        [string[]]$Rest
    )

    $projectRoot = $Root
    if ([string]::IsNullOrWhiteSpace($projectRoot)) {
        $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($git) {
            $top = & $git.Source rev-parse --show-toplevel 2>$null | Select-Object -First 1
            if (-not [string]::IsNullOrWhiteSpace([string]$top)) {
                $projectRoot = [string]$top
            }
        }
        if ([string]::IsNullOrWhiteSpace($projectRoot)) { $projectRoot = (Get-Location).Path }
    }
    $target = Join-Path $projectRoot '.tmuxp.yaml'

    if (-not (Test-Path -LiteralPath $target -PathType Leaf)) {
        Write-Error "no project layout at $target (run: tmuxp-init)"
        return
    }

    $editor = if ([string]::IsNullOrWhiteSpace($env:EDITOR)) { 'nvim' } else { $env:EDITOR }
    if (-not (Get-Command $editor -ErrorAction SilentlyContinue)) {
        Write-Error "tmuxp-edit: editor not found: $editor"
        return
    }
    & $editor $target
}
