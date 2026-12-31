#Requires -Version 7.0
<#
.SYNOPSIS
Provision a native Windows workstation from a fresh clone.

.DESCRIPTION
Installs Git, mise and chezmoi with winget, applies the dotfiles source and
installs the generated winget manifest for the active profile.

.PARAMETER DotfilesDir
Clone destination (default: ~/dev/src/github.com/ca971/dotfiles).

.PARAMETER SkipPackages
Skip the winget manifest phase.
#>

[CmdletBinding()]
param(
    [string]$DotfilesDir = (Join-Path $HOME 'dev/src/github.com/ca971/dotfiles'),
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
    Invoke-RestMethod 'https://mise.run/powershell' | Invoke-Expression
    if (-not (Test-Command mise)) {
        $miseDir = Join-Path $HOME '.local/bin'
        if (Test-Path -LiteralPath (Join-Path $miseDir 'mise.exe')) {
            $env:PATH = "$miseDir;$env:PATH"
        }
    }
}

mise trust "$DotfilesDir/.mise.toml"

# Install only the tools that have a windows-x64 entry in mise.lock: fish,
# tmux and bats are POSIX-only and would make a plain `mise install` fail.
$lockText = Get-Content -LiteralPath (Join-Path $DotfilesDir 'mise.lock') -Raw
$windowsTools = [regex]::Matches($lockText, '\[tools\.([A-Za-z0-9_-]+)\."platforms\.windows-x64"\]') |
    ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
if ($windowsTools.Count -gt 0) {
    Write-Step "Installing $($windowsTools.Count) Windows-capable tools with mise"
    mise install @windowsTools
}
else {
    mise install
}
$ageIdentity = Join-Path $HOME '.config/age/dotfiles-pq.txt'
if (Test-Path -LiteralPath $ageIdentity) {
    mise exec -- chezmoi --source $DotfilesDir apply
}
else {
    Write-Step 'No age identity: applying non-encrypted files only'
    mise exec -- chezmoi --source $DotfilesDir apply --exclude encrypted
}

if (-not $SkipPackages) {
    Write-Step 'Installing the winget manifest'
    $manifest = Join-Path $DotfilesDir 'manifests/winget-packages.txt'
    Get-Content -LiteralPath $manifest | ForEach-Object {
        $line = ($_ -replace '#.*$', '').Trim()
        if ($line) {
            winget install --id $line --exact --accept-source-agreements --accept-package-agreements
        }
    }

    Write-Step 'Installing Scoop'
    if (-not (Test-Command scoop)) {
        try {
            Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force -ErrorAction SilentlyContinue
            Invoke-RestMethod -Uri 'https://get.scoop.sh' | Invoke-Expression
        }
        catch {
            Write-Warning "Scoop install failed: $($_.Exception.Message)"
        }
    }

    $scoopManifest = Join-Path $DotfilesDir 'manifests/scoop.json'
    if (Test-Path -LiteralPath $scoopManifest) {
        Write-Step 'Installing the Scoop apps manifest'
        $scoopShims = Join-Path $HOME 'scoop/shims'
        if (Test-Path -LiteralPath $scoopShims) {
            $env:PATH = "$scoopShims;$env:PATH"
        }
        if (Test-Command scoop) {
            try {
                & scoop import $scoopManifest
            }
            catch {
                Write-Warning "Scoop import failed: $($_.Exception.Message)"
            }
        }
        else {
            Write-Warning 'scoop is not on PATH; skipping the Scoop apps manifest'
        }
    }

    Write-Step 'Installing PowerShell modules (PSReadLine, z, PSFzf, Terminal-Icons)'
    foreach ($moduleName in @('PSReadLine', 'z', 'PSFzf', 'Terminal-Icons')) {
        if (-not (Get-Module -ListAvailable -Name $moduleName)) {
            try {
                Install-Module -Name $moduleName -Scope CurrentUser -Force -AllowClobber
            }
            catch {
                Write-Warning "Module $moduleName failed: $($_.Exception.Message)"
            }
        }
    }
}

Write-Step 'Done'
