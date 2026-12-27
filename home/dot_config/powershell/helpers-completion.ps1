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
