#Requires -Version 7.0
<#
.SYNOPSIS
Validate the native Windows support on a windows-latest runner.

.DESCRIPTION
Checks the winget manifest, parses the PowerShell files and verifies the
Windows-only chezmoiignore loader wiring. Does not need mise or bats.
#>

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot

function Assert-True($condition, [string]$message) {
    if (-not $condition) { throw "windows-ci-check: $message" }
}

$manifest = Join-Path $repo 'manifests/winget-packages.txt'
Assert-True (Test-Path -LiteralPath $manifest) 'winget manifest missing'
$entries = @(Get-Content -LiteralPath $manifest | Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*#' })
Assert-True ($entries -contains 'Git.Git') 'Git.Git missing from the winget manifest'
Assert-True ($entries -contains 'Microsoft.PowerShell') 'Microsoft.PowerShell missing from the winget manifest'

foreach ($file in @('install.ps1', 'home/dot_documents/PowerShell/Microsoft.PowerShell_profile.ps1', 'home/dot_config/powershell/Microsoft.PowerShell_profile.ps1')) {
    $path = Join-Path $repo $file
    Assert-True (Test-Path -LiteralPath $path) "missing file: $file"
    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors)
    Assert-True ($errors.Count -eq 0) "parse errors in $file"
}

$ignore = Get-Content -LiteralPath (Join-Path $repo 'home/.chezmoiignore') -Raw
Assert-True ($ignore -match 'chezmoi\.os') 'chezmoiignore is not OS conditional'
Assert-True ($ignore -match 'Documents/PowerShell/Microsoft\.PowerShell_profile\.ps1') 'Windows loader is not ignored on other platforms'

Write-Host 'windows-ci-check: OK'
