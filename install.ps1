#Requires -Version 7.0
<#
.SYNOPSIS
Provision a native Windows workstation from a fresh clone.

.DESCRIPTION
Installs Git, mise and chezmoi with winget, applies the dotfiles source and
installs the generated winget manifest for the active profile.

.PARAMETER DotfilesDir
Clone destination (default: ~/dotfiles).

.PARAMETER SkipPackages
Skip the winget manifest phase.
#>

[CmdletBinding()]
param(
    [string]$DotfilesDir = (Join-Path $HOME 'dotfiles'),
    [string]$Repo = 'https://github.com/ca971/dotfiles.git',
    [string]$Branch = 'main',
    [switch]$SkipPackages
)

$ErrorActionPreference = 'Stop'

function Write-Step([string]$Message) { Write-Host "==> $Message" }

function Test-Command([string]$Name) {
    return [bool](Get-Command -Name $Name -ErrorAction SilentlyContinue)
}

if (-not (Test-Command git)) {
    Write-Step 'Installing Git with winget'
    winget install --id Git.Git --exact --accept-source-agreements --accept-package-agreements
}

if (-not (Test-Path -LiteralPath $DotfilesDir)) {
    Write-Step "Cloning $Repo into $DotfilesDir"
    git clone --branch $Branch $Repo $DotfilesDir
}

Set-Location -LiteralPath $DotfilesDir

if (-not (Test-Command mise)) {
    Write-Step 'Installing mise'
    Invoke-RestMethod 'https://mise.run/powershell.ps1' | Invoke-Expression
}

mise trust "$DotfilesDir/.mise.toml"
mise install
mise exec -- chezmoi --source $DotfilesDir apply

if (-not $SkipPackages) {
    Write-Step 'Installing the winget manifest'
    $manifest = Join-Path $DotfilesDir 'manifests/winget-packages.txt'
    Get-Content -LiteralPath $manifest | ForEach-Object {
        $line = ($_ -replace '#.*$', '').Trim()
        if ($line) {
            winget install --id $line --exact --accept-source-agreements --accept-package-agreements
        }
    }
}

Write-Step 'Done'
