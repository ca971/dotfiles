# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/complex-aliases.ps1
# @description PowerShell 7 adaptation of the 22 "complex" aliases from
#              definitions/aliases.toml (POSIX pipes, variables and chained
#              commands) as idiomatic PowerShell functions.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         definitions/aliases.toml, shells/bash/complex-aliases.bash
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_COMPLEX_ALIASES_LOADED) { return }
$global:__DOTFILES_POWERSHELL_COMPLEX_ALIASES_LOADED = $true

# ── general ─────────────────────────────────────────────────────────────────

function reload {
    # PowerShell has no exec: open a fresh login shell, then return on exit.
    $shell = if ($env:SHELL) { $env:SHELL } else { (Get-Process -Id $PID).Path }
    if (-not $shell) { $shell = 'pwsh' }
    & $shell -l
}

# ── navigation ──────────────────────────────────────────────────────────────

function cdc {
    $target = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME '.config' }
    Set-Location -LiteralPath $target
}

function cdz {
    $target = if ($env:DOTFILES_DIR) { $env:DOTFILES_DIR } else { Join-Path $HOME 'dev/src/github.com/ca971/dotfiles' }
    Set-Location -LiteralPath $target
}

# ── system ──────────────────────────────────────────────────────────────────

# Search processes by name or executable path (case-insensitive regex).
function psg {
    param(
        [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
        [string[]]$Pattern
    )

    if (-not $Pattern) { Write-Error 'usage: psg <pattern> [...]'; return }
    $regex = $Pattern -join ' '
    Get-Process | Where-Object { $_.ProcessName -match $regex -or $_.Path -match $regex }
}

function topmem {
    Get-Process | Sort-Object -Property WorkingSet64 -Descending | Select-Object -First 20 |
        Select-Object Id, ProcessName,
            @{ Name = 'MemoryMB'; Expression = { [math]::Round($_.WorkingSet64 / 1MB, 1) } },
            @{ Name = 'CPU(s)'; Expression = { [math]::Round([double]$_.CPU, 1) } }
}

function topcpu {
    Get-Process | Sort-Object -Property CPU -Descending | Select-Object -First 20 |
        Select-Object Id, ProcessName,
            @{ Name = 'CPU(s)'; Expression = { [math]::Round([double]$_.CPU, 1) } },
            @{ Name = 'MemoryMB'; Expression = { [math]::Round($_.WorkingSet64 / 1MB, 1) } }
}

function usage {
    if ($IsLinux) { & df -h --total @args } else { & df -h @args }
}

# ── encoding ────────────────────────────────────────────────────────────────

function uuid { [guid]::NewGuid().ToString() }

# ── misc ────────────────────────────────────────────────────────────────────

function dirsize {
    param([Parameter(Position = 0)][string]$Path = '.')

    & du -sh $Path
}

# ── dev ─────────────────────────────────────────────────────────────────────

# Change to $DEV_HOME (optionally below it).
function dev {
    param([Parameter(Position = 0)][string]$Subpath)

    if ([string]::IsNullOrWhiteSpace($env:DEV_HOME)) { Write-Error 'DEV_HOME is not set.'; return }
    $target = if ($Subpath) { Join-Path $env:DEV_HOME $Subpath } else { $env:DEV_HOME }
    Set-Location -LiteralPath $target
}

function work { dev 'projects/work' }
function lab { dev 'lab' }
function infra { dev 'infra' }
function dt { dev 'src/github.com/ca971/dotfiles' }

# ── eza ─────────────────────────────────────────────────────────────────────

# List symlinks in the current directory (native replacement for eza | rg).
function lnk {
    Get-ChildItem -Force @args | Where-Object { $_.LinkType } |
        Select-Object Mode, LastWriteTime, Length, Name, Target
}

# ── git ─────────────────────────────────────────────────────────────────────

function glg {
    $format = '%C(auto)%h%d %s %C(dim)(%ar) %C(blue)<%an>%Creset'
    git log --graph "--pretty=format:$format" --all @args
}

# ── brew / mise / apt / dnf (external command wrappers) ─────────────────────

function brewup {
    if (-not (Get-Command brew -ErrorAction SilentlyContinue)) {
        Write-Error 'brewup: brew is not installed.'
        return
    }
    brew update && brew upgrade && brew cleanup --prune=7
}

function ruby-fix {
    if (-not (Get-Command mise -ErrorAction SilentlyContinue)) {
        Write-Error 'ruby-fix: mise is not installed.'
        return
    }
    mise uninstall ruby@latest && mise install ruby@latest
}

function aptup {
    if (-not $IsLinux) { Write-Error 'aptup: apt is only available on Linux.'; return }
    sudo apt update && sudo apt upgrade -y
}

function aptfull {
    if (-not $IsLinux) { Write-Error 'aptfull: apt is only available on Linux.'; return }
    sudo apt update && sudo apt full-upgrade -y
}

function aptclean {
    if (-not $IsLinux) { Write-Error 'aptclean: apt is only available on Linux.'; return }
    sudo apt autoremove -y && sudo apt autoclean
}

function dnfclean {
    if (-not $IsLinux) { Write-Error 'dnfclean: dnf is only available on Linux.'; return }
    sudo dnf clean all && sudo dnf autoremove -y
}
