# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-interactive.ps1
# @description Interactive PowerShell integration ported from fish: terminal
#              window title, PSReadLine key bindings and a command-not-found
#              hint.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         home/dot_config/fish/functions/fish_title.fish,
#              home/dot_config/fish/functions/fish_user_key_bindings.fish,
#              home/dot_config/fish/functions/fish_command_not_found.fish
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_INTERACTIVE_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_INTERACTIVE_LOADED = $true

# ── Window title (fish_title) ────────────────────────────────────────────────

# Build the terminal title: the abbreviated cwd, prefixed with the short
# hostname over SSH (fish_title equivalent).
function _dotfiles_window_title {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Path = (Get-Location).Path
    )

    $prefix = ''
    if (-not [string]::IsNullOrWhiteSpace($env:SSH_CONNECTION)) {
        $hostName = $null
        try { $hostName = [System.Net.Dns]::GetHostName() } catch { }
        if ([string]::IsNullOrWhiteSpace($hostName)) { $hostName = $env:HOSTNAME }
        if (-not [string]::IsNullOrWhiteSpace($hostName)) {
            $prefix = (($hostName -split '\.')[0]) + ': '
        }
    }

    $display = $Path
    if (-not [string]::IsNullOrWhiteSpace($HOME)) {
        $homePath = $HOME.TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)
        $comparison = if ($IsWindows -or $IsMacOS) {
            [System.StringComparison]::OrdinalIgnoreCase
        } else {
            [System.StringComparison]::Ordinal
        }
        if ([string]::Equals($display, $homePath, $comparison)) {
            $display = '~'
        } elseif ($display.StartsWith($homePath + [IO.Path]::DirectorySeparatorChar, $comparison)) {
            $display = '~' + $display.Substring($homePath.Length)
        }
    }

    if ($display.Length -gt 1) {
        $parts = @($display -split '[\\/]')
        for ($i = 0; $i -lt ($parts.Count - 1); $i++) {
            $part = $parts[$i]
            if ($part.Length -gt 1 -and $part -notin @('~', '..') -and $part -notmatch '^[A-Za-z]:$') {
                $parts[$i] = $part.Substring(0, 1)
            }
        }
        $display = $parts -join [IO.Path]::DirectorySeparatorChar
    }

    return (($prefix + $display) -replace '[\x00-\x1f\x7f]', ' ')
}

# Wrap the existing prompt (starship's, itself wrapped by zoxide) so the
# window title is refreshed without changing what the prompt returns.
if ($null -ne $function:prompt) {
    $global:__dotfiles_prompt_without_window_title = $function:prompt

    function global:prompt {
        $dotfilesQuestion = $global:?
        $dotfilesExitCode = $global:LASTEXITCODE

        try {
            $title = _dotfiles_window_title
            if ($title -and $null -ne $Host.UI -and $null -ne $Host.UI.RawUI) {
                $Host.UI.RawUI.WindowTitle = $title
            }
        } catch { }

        $global:LASTEXITCODE = $dotfilesExitCode
        if ($dotfilesQuestion) { $null = 1 } else { Write-Error '' -ErrorAction Ignore }

        & $global:__dotfiles_prompt_without_window_title
    }
}

# ── PSReadLine key bindings (fish_user_key_bindings) ─────────────────────────

if (Get-Command Set-PSReadLineKeyHandler -ErrorAction SilentlyContinue) {
    try {
        # Alt+Z — prefix the command line with `sudo `.
        # Chord letters are case-sensitive: "Alt+z" is the plain Alt+Z key;
        # "Alt+Z" would register Shift+Alt+Z instead.
        Set-PSReadLineKeyHandler -Key Alt+z -BriefDescription 'sudo prefix' `
            -Description 'Insert "sudo " at the start of the command line' -ScriptBlock {
            param($key, $arg)

            $line = $null
            $cursor = $null
            [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

            if ($line -match '^\s*sudo(\s|$)') { return }
            [Microsoft.PowerShell.PSConsoleReadLine]::Replace(0, 0, 'sudo ')
        }
    } catch { }

    try {
        # Ctrl+G — edit the current command line in $env:EDITOR. PSReadLine's
        # built-in ViEditVisually also works in Emacs mode and honours
        # $env:VISUAL / $env:EDITOR.
        # Lowercase "g" matches the plain Ctrl+G key; "Ctrl+G" would register
        # Shift+Ctrl+G instead.
        Set-PSReadLineKeyHandler -Key Ctrl+g -Function ViEditVisually
    } catch { }
}

# ── Command-not-found hints (fish_command_not_found) ────────────────────────

if ($PSVersionTable.PSVersion -ge [version]'7.4' -and
    $ExecutionContext.InvokeCommand.PSObject.Properties['CommandNotFoundAction']) {

    $global:__dotfiles_command_not_found_action = {
        param($CommandName, $CommandLookupEventArgs)

        # PowerShell retries a failed lookup as "get-<name>" first; skip that
        # synthetic pass so the hint is only printed for the real command.
        if ($CommandName -like 'get-*') { return }
        if ($global:__dotfiles_command_not_found_busy) { return }

        # Do not add hints to explicit Get-Command probes (scripts commonly
        # probe for missing tools with -ErrorAction SilentlyContinue).
        if ($MyInvocation.Line -match '(?i)\bGet-Command\b') { return }

        $global:__dotfiles_command_not_found_busy = $true
        try {
            $hint = $null
            if (Get-Command brew -CommandType Application -ErrorAction SilentlyContinue) {
                $hint = "brew install $CommandName"
            } elseif (Get-Command winget -CommandType Application -ErrorAction SilentlyContinue) {
                $hint = "winget install $CommandName"
            } elseif (Get-Command apt -CommandType Application -ErrorAction SilentlyContinue) {
                $hint = "sudo apt install $CommandName"
            } elseif (Get-Command dnf -CommandType Application -ErrorAction SilentlyContinue) {
                $hint = "sudo dnf install $CommandName"
            } elseif (Get-Command pacman -CommandType Application -ErrorAction SilentlyContinue) {
                $hint = "sudo pacman -S $CommandName"
            }

            if ($hint) { $Host.UI.WriteErrorLine("       hint: $hint") }
            $Host.UI.WriteErrorLine("       hint: Get-Command $CommandName -All")
        } catch { }
        finally {
            $global:__dotfiles_command_not_found_busy = $false
        }
    }

    $ExecutionContext.InvokeCommand.CommandNotFoundAction = $global:__dotfiles_command_not_found_action
}
