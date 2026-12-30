# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-completion.ps1
# @description SSH host-alias completion for tssh/mssh, ported from
#              __dotfiles_ssh_hosts.fish and the tssh/mssh fish completions.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         home/dot_config/fish/functions/__dotfiles_ssh_hosts.fish,
#              home/dot_config/fish/completions/tssh.fish,
#              home/dot_config/fish/completions/mssh.fish
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_COMPLETION_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_COMPLETION_LOADED = $true

# List the concrete Host aliases from ~/.ssh/config (wildcard patterns skipped).
function _dotfiles_ssh_config_hosts {
    [CmdletBinding()]
    param()

    $configPath = Join-Path $HOME '.ssh/config'
    if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) { return }

    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($line in (Get-Content -LiteralPath $configPath -ErrorAction SilentlyContinue)) {
        if ($line -match '^\s*Host\s+(.+?)\s*$') {
            $hostValue = $Matches[1] -replace '\s+#.*$', ''
            foreach ($hostName in ($hostValue -split '\s+')) {
                if ([string]::IsNullOrWhiteSpace($hostName)) { continue }
                if ($hostName -match '[*?!]') { continue }
                if ($seen.Add($hostName)) { $hostName }
            }
        }
    }
}

if (Get-Command Register-ArgumentCompleter -ErrorAction SilentlyContinue) {
    $__dotfilesSshHostCompleter = {
        param($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)

        foreach ($hostName in (_dotfiles_ssh_config_hosts)) {
            if ($hostName -like "$wordToComplete*") {
                [System.Management.Automation.CompletionResult]::new(
                    $hostName,
                    $hostName,
                    'ParameterValue',
                    "SSH host alias $hostName")
            }
        }
    }

    foreach ($__dotfilesSshCommand in @('tssh', 'mssh')) {
        Register-ArgumentCompleter -CommandName $__dotfilesSshCommand -ParameterName 'HostName' `
            -ScriptBlock $__dotfilesSshHostCompleter
    }
}

# ── dot CLI completion (PowerShell 7 native argument completer) ─────────────
$__dotfilesDotCompleter = {
    param($wordToComplete, $commandAst, $cursorPosition)

    $commands = @('help', 'h', 'version', 'v', 'status', 'st', 'info', 'i', 'doctor', 'doc', 'dr', 'check', 'plan', 'apply', 'generate', 'gen', 'g', 'update', 'up', 'theme', 'th', 'local', 'lo', 'edit', 'e', 'path', 'cheatsheet', 'cd')
    $themeActions = @('powerline', 'minimal', 'nerd', 'list', 'ls', 'l', 'preview', 'p', 'palette', 'pal', 'separator', 'sep')
    $localActions = @('status', 'st', 'list', 'ls', 'path', 'init', 'validate', 'check', 'doctor', 'edit', 'e', 'backup', 'restore')
    $palettes = @('catppuccin_mocha', 'catppuccin_macchiato', 'catppuccin_frappe', 'catppuccin_latte', 'tokyonight', 'gruvbox_material', 'nord', 'rose_pine', 'kanagawa', 'everforest', 'solarized_osaka', 'nvim_statusline')
    $separators = @('slant', 'powerline', 'round')

    $elements = @($commandAst.CommandElements | ForEach-Object { $_.Extent.Text })
    $words = @($elements | Select-Object -Skip 1)
    if ($wordToComplete -and $words.Count -gt 0 -and $words[-1] -eq $wordToComplete) {
        $words = @($words | Select-Object -First ($words.Count - 1))
    }

    $candidates = @()
    if ($words.Count -eq 0) {
        $candidates = $commands
    } elseif ($words[0] -in @('theme', 'th')) {
        if ($words.Count -eq 1) { $candidates = $themeActions }
        elseif ($words.Count -eq 2) {
            if ($words[1] -in @('powerline', 'nerd', 'palette', 'pal')) { $candidates = $palettes }
            elseif ($words[1] -in @('separator', 'sep')) { $candidates = $separators }
        } elseif ($words.Count -eq 3 -and $words[1] -in @('powerline', 'nerd')) { $candidates = $separators }
    } elseif ($words[0] -in @('local', 'lo')) {
        if ($words.Count -eq 1) { $candidates = $localActions }
    } elseif ($words[0] -eq 'path') {
        $candidates = @('--check', '--raw', '--help', '-h')
    } elseif ($words[0] -in @('update', 'up')) {
        $candidates = @('--dry-run', '--help', '-h')
    }

    foreach ($candidate in $candidates) {
        if ($candidate -like "$wordToComplete*") {
            [System.Management.Automation.CompletionResult]::new($candidate, $candidate, 'ParameterValue', $candidate)
        }
    }
}

if (Get-Command Register-ArgumentCompleter -ErrorAction SilentlyContinue) {
    Register-ArgumentCompleter -Native -CommandName dot -ScriptBlock $__dotfilesDotCompleter
}
