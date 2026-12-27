# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-update.ps1
# @description PowerShell port of the fish-update family: dotfiles config pull,
#              SSOT regeneration, tool upgrades, system upgrade and a dry-run
#              check.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         home/dot_config/fish/functions/fish-update*.fish
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_UPDATE_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_UPDATE_LOADED = $true

# Update dotfiles config, SSOT, tools and system packages.
# Scopes: all (default), config, ssot, plugins, tools, system.
function pwsh-update {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [ValidateSet('all', 'config', 'ssot', 'plugins', 'tools', 'system')]
        [string]$Scope = 'all'
    )

    $started = Get-Date

    Write-Host ''
    Write-Host "  🔄 PowerShell Update — scope: $Scope"
    Write-Host '  ═══════════════════════════════════'
    Write-Host ''

    if ($Scope -in @('all', 'plugins')) {
        Write-Host '  Plugins:   not applicable — PowerShell has no plugin manager'
    }

    $steps = [System.Collections.Generic.List[object]]::new()

    if ($Scope -in @('all', 'config')) {
        if (Get-Command git -ErrorAction SilentlyContinue) {
            $steps.Add([pscustomobject]@{
                    Name   = 'Pull dotfiles from Git'
                    Action = { git -C $env:DOTFILES_DIR pull --rebase --autostash }
                })
        } else {
            Write-Host '  ⚠ git is not installed — skipping dotfiles pull'
        }
    }

    if ($Scope -in @('all', 'ssot')) {
        if (Get-Command just -ErrorAction SilentlyContinue) {
            $steps.Add([pscustomobject]@{
                    Name   = 'Regenerate SSOT files'
                    Action = {
                        Push-Location -LiteralPath $env:DOTFILES_DIR
                        try { just generate }
                        finally { Pop-Location }
                    }
                })
        } else {
            Write-Host '  ⚠ just is not installed — skipping SSOT regeneration'
        }
    }

    if ($Scope -in @('all', 'tools')) {
        if (Get-Command mise -ErrorAction SilentlyContinue) {
            $steps.Add([pscustomobject]@{
                    Name   = 'Upgrade mise tools'
                    Action = { mise upgrade --yes }
                })
        }
        if (Get-Command atuin -ErrorAction SilentlyContinue) {
            $steps.Add([pscustomobject]@{
                    Name   = 'Sync Atuin history'
                    Action = { atuin sync }
                })
        }
        if (Get-Command tldr -ErrorAction SilentlyContinue) {
            $steps.Add([pscustomobject]@{
                    Name   = 'Update TLDR cache'
                    Action = { tldr --update }
                })
        }
    }

    if ($Scope -in @('all', 'system')) {
        if (Get-Command topgrade -ErrorAction SilentlyContinue) {
            $steps.Add([pscustomobject]@{
                    Name   = 'System upgrade (topgrade)'
                    Action = { topgrade --yes --cleanup }
                })
        }
    }

    $results = [System.Collections.Generic.List[object]]::new()
    $index = 0
    foreach ($step in $steps) {
        $index++
        Write-Host -NoNewline ("  [{0}] {1}..." -f $index, $step.Name)

        $output = $null
        $exitCode = $null
        $ok = $false
        $previousErrorActionPreference = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Stop'
            $global:LASTEXITCODE = 0
            $output = & $step.Action *>&1
            $exitCode = $LASTEXITCODE
            $ok = ($null -eq $exitCode -or $exitCode -eq 0)
        } catch {
            $output = @($_.Exception.Message)
            $ok = $false
        } finally {
            $ErrorActionPreference = $previousErrorActionPreference
        }

        if ($ok) { Write-Host ' ✅' } else { Write-Host ' ❌' }
        $results.Add([pscustomobject]@{
                Name     = $step.Name
                Ok       = $ok
                Output   = $output
                ExitCode = $exitCode
            })
    }

    $failed = @($results | Where-Object { -not $_.Ok })
    $successCount = $results.Count - $failed.Count
    $elapsed = [int]((Get-Date) - $started).TotalSeconds

    if ($failed.Count -gt 0) {
        Write-Host ''
        foreach ($result in $failed) {
            Write-Host "  ❌ $($result.Name)"
            $detail = ($result.Output | Out-String).Trim()
            if ($detail) {
                foreach ($line in ($detail -split '\r?\n')) {
                    Write-Host "     $line"
                }
            }
        }
    }

    Write-Host ''
    Write-Host '  ═══════════════════════════════════'
    Write-Host "  Total:   $($results.Count) steps"
    Write-Host "  Success: $successCount ✅"
    if ($failed.Count -gt 0) {
        Write-Host "  Failed:  $($failed.Count) ❌"
    }
    Write-Host "  Time:    ${elapsed}s"
    Write-Host '  ═══════════════════════════════════'
    Write-Host ''

    if ($failed.Count -gt 0) {
        $global:LASTEXITCODE = 1
        Write-Error 'Some update steps failed — check output above' -ErrorAction Stop
        return
    }
    Write-Host '  All updates completed successfully'
}

# Update only the dotfiles config (git pull).
function pwsh-update-config { pwsh-update config }

# Regenerate only the SSOT files (just generate).
function pwsh-update-ssot { pwsh-update ssot }

# Run only the plugins scope (not applicable: PowerShell has no plugin manager).
function pwsh-update-plugins { pwsh-update plugins }

# Run only the system upgrade (topgrade).
function pwsh-update-system { pwsh-update system }

# Show what pwsh-update would do without changing anything (dry run).
function pwsh-update-check {
    [CmdletBinding()]
    param()

    Write-Host ''
    Write-Host '  🔍 Update Check'
    Write-Host '  ─────────────────────────────────'

    Write-Host -NoNewline '  Config:    '
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Host 'git not installed'
    } else {
        $fetchOutput = & git -C $env:DOTFILES_DIR fetch --dry-run 2>&1
        $fetchExitCode = $LASTEXITCODE
        $fetchText = ($fetchOutput | Out-String).Trim()
        if ($fetchExitCode -ne 0) {
            Write-Host 'check failed ❌'
        } elseif ($fetchText) {
            Write-Host 'updates available'
        } else {
            Write-Host 'up to date ✅'
        }
    }

    Write-Host '  Plugins:   not applicable — PowerShell has no plugin manager'

    Write-Host -NoNewline '  Mise:      '
    if (-not (Get-Command mise -ErrorAction SilentlyContinue)) {
        Write-Host 'not installed'
    } else {
        $outdatedOutput = @(& mise outdated 2>$null)
        $outdatedExitCode = $LASTEXITCODE
        if ($outdatedExitCode -ne 0) {
            Write-Host 'check failed ❌'
        } else {
            $outdatedCount = @($outdatedOutput | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) }).Count
            if ($outdatedCount -gt 0) {
                Write-Host "$outdatedCount tools outdated"
            } else {
                Write-Host 'up to date ✅'
            }
        }
    }

    Write-Host '  ─────────────────────────────────'
    Write-Host ''
}
