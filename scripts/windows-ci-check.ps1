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

$wingetJson = Join-Path $repo 'manifests/winget.json'
Assert-True (Test-Path -LiteralPath $wingetJson) 'winget.json missing'
$wingetData = Get-Content -LiteralPath $wingetJson -Raw | ConvertFrom-Json
$wingetIds = @($wingetData.Sources[0].Packages | ForEach-Object { $_.Id })
Assert-True ($wingetData.'$schema' -eq 'https://aka.ms/winget-packages.schema.1.0.json') 'winget.json schema is wrong'
Assert-True ($wingetData.WinGetVersion -eq '1.0.0') 'winget.json WinGetVersion is wrong'
Assert-True ($wingetData.Sources[0].SourceDetails.Name -eq 'winget') 'winget.json source name is wrong'
Assert-True (($wingetIds -join "`n") -eq ($entries -join "`n")) 'winget.json packages differ from winget-packages.txt'

$scoopJson = Join-Path $repo 'manifests/scoop.json'
Assert-True (Test-Path -LiteralPath $scoopJson) 'scoop.json missing'
$scoopData = Get-Content -LiteralPath $scoopJson -Raw | ConvertFrom-Json
$scoopNames = @($scoopData.apps | ForEach-Object { $_.Name })
$scoopSource = @(Get-Content -LiteralPath (Join-Path $repo 'manifests/sources/scoop-apps.txt') | Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*#' } | ForEach-Object { ($_ -replace '\s+#.*$', '').Trim() })
Assert-True ($scoopData.buckets[0].Name -eq 'main') 'scoop.json bucket is not main'
Assert-True (($scoopNames -join "`n") -eq ($scoopSource -join "`n")) 'scoop.json apps differ from scoop-apps.txt'
Assert-True ($scoopNames -contains 'starship') 'starship missing from scoop.json'
Assert-True ($scoopNames -contains 'zoxide') 'zoxide missing from scoop.json'
Assert-True ($scoopNames -contains 'direnv') 'direnv missing from scoop.json'
Assert-True ($scoopNames -contains 'atuin') 'atuin missing from scoop.json'

foreach ($file in @('install.ps1', 'home/Documents/PowerShell/Microsoft.PowerShell_profile.ps1', 'home/dot_config/powershell/Microsoft.PowerShell_profile.ps1')) {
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

# Functional test of the Windows profile loader with a stub shared profile.
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("dotfiles-win-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path (Join-Path $tmp '.config/powershell') -Force | Out-Null
Set-Content -LiteralPath (Join-Path $tmp '.config/powershell/Microsoft.PowerShell_profile.ps1') -Value '$global:__dotfiles_stub_loaded = $true'

$savedEnv = @{
    HOME = $env:HOME; USERPROFILE = $env:USERPROFILE; XDG_CONFIG_HOME = $env:XDG_CONFIG_HOME; DOTFILES_DIR = $env:DOTFILES_DIR
}
try {
    $env:USERPROFILE = $tmp
    $env:HOME = $null
    $env:XDG_CONFIG_HOME = $null
    $env:DOTFILES_DIR = $null
    . (Join-Path $repo 'home/Documents/PowerShell/Microsoft.PowerShell_profile.ps1')
    Assert-True ($env:HOME -eq $tmp) 'loader did not set HOME from USERPROFILE'
    Assert-True ($env:XDG_CONFIG_HOME -eq (Join-Path $tmp '.config')) 'loader did not set XDG_CONFIG_HOME'
    Assert-True ($global:__dotfiles_stub_loaded) 'loader did not source the shared profile'
}
finally {
    foreach ($key in $savedEnv.Keys) { Set-Item -Path "Env:$key" -Value $savedEnv[$key] }
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host 'windows-ci-check: loader OK'
