#Requires -Version 7.0
<#
.SYNOPSIS
Validate a deployed native Windows profile.

.DESCRIPTION
Checks that the shared profile and the Windows-only loader are present, then
loads the profile through pwsh and verifies the expected markers and alias.
Intended for the Windows clean-room after install.ps1.
#>

$ErrorActionPreference = 'Stop'

function Assert-True($condition, [string]$message) {
    if (-not $condition) { throw "windows-doctor: $message" }
}

$homeDir = if ($env:HOME) { $env:HOME } else { $HOME }
$shared = Join-Path $homeDir '.config/powershell/Microsoft.PowerShell_profile.ps1'
$loader = Join-Path $homeDir 'Documents/PowerShell/Microsoft.PowerShell_profile.ps1'
Assert-True (Test-Path -LiteralPath $shared) "shared profile missing: $shared"
Assert-True (Test-Path -LiteralPath $loader) "Windows loader missing: $loader"

$pwsh = Get-Command pwsh -ErrorAction SilentlyContinue
Assert-True ($pwsh) 'pwsh is not on PATH'
$profileOut = & $pwsh.Source -NoLogo -Command 'Write-Output "PS_PROFILE_LOADED"; if ($env:XDG_CONFIG_HOME -eq (Join-Path $env:HOME ".config")) { Write-Output "XDG_OK" }; if ((Get-Command gs -ErrorAction SilentlyContinue).CommandType -eq "Alias") { Write-Output "ALIAS_OK" }'
Assert-True ($LASTEXITCODE -eq 0) "PowerShell profile load failed (exit $LASTEXITCODE)"
$joined = $profileOut -join "`n"
foreach ($marker in @('PS_PROFILE_LOADED', 'XDG_OK', 'ALIAS_OK')) {
    Assert-True ($joined -match $marker) "missing profile marker: $marker"
}

Write-Host 'windows-doctor: OK'
