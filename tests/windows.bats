#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/windows.bats
# @description Bats checks for native Windows support: winget manifest,
#              install.ps1, the Windows profile loader and its chezmoiignore.
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         docs/PLATFORMS.md, install.ps1
# ═══════════════════════════════════════════════════════════════════════════

setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
}

@test "WinGet Configuration DSC is generated from the winget manifest" {
  [ -s "$repo/manifests/winget-config.dsc.yaml" ]
  grep -q 'configurationVersion: 0.2.0' "$repo/manifests/winget-config.dsc.yaml"
  grep -q 'resource: Microsoft.WinGet.DSC/WinGetPackage' "$repo/manifests/winget-config.dsc.yaml"
  grep -q '^      id: Git.Git$' "$repo/manifests/winget-config.dsc.yaml"
  grep -q 'source: winget' "$repo/manifests/winget-config.dsc.yaml"
}

@test "Windows installer and winget manifest exist" {
  [ -f "$repo/install.ps1" ]
  [ -s "$repo/manifests/winget-packages.txt" ]
  [ -s "$repo/manifests/sources/winget-packages.txt" ]
  grep -q '^Git.Git$' "$repo/manifests/winget-packages.txt"
  grep -q '^Microsoft.PowerShell$' "$repo/manifests/winget-packages.txt"
  grep -Fq 'manifests/winget-packages.txt' "$repo/install.ps1"
}

@test "Windows PowerShell files parse" {
  command -v pwsh >/dev/null || skip "pwsh is not installed"
  for file in install.ps1 \
    home/Documents/PowerShell/Microsoft.PowerShell_profile.ps1 \
    home/dot_config/powershell/Microsoft.PowerShell_profile.ps1; do
    run pwsh -NoProfile -Command "\$e=\$null; [void][System.Management.Automation.Language.Parser]::ParseFile('$repo/$file',[ref]\$null,[ref]\$e); if (\$e.Count -gt 0) { \$e | Out-String | Write-Output; exit 1 }"
    [ "$status" -eq 0 ]
  done
}

@test "Windows profile loader is Windows-only via chezmoiignore" {
  grep -Fq 'chezmoi.os' "$repo/home/.chezmoiignore"
  grep -Fq 'Documents/PowerShell/Microsoft.PowerShell_profile.ps1' "$repo/home/.chezmoiignore"
  grep -Fq 'XDG_CONFIG_HOME' "$repo/home/Documents/PowerShell/Microsoft.PowerShell_profile.ps1"
  grep -Fq 'USERPROFILE' "$repo/home/Documents/PowerShell/Microsoft.PowerShell_profile.ps1"
}

@test "mise.lock carries windows-x64 entries and install.ps1 uses the right mise URL" {
  grep -q 'platforms.windows-x64' "$repo/mise.lock"
  grep -Fq 'https://mise.run/powershell' "$repo/install.ps1"
  ! grep -Fq 'mise.run/powershell.ps1' "$repo/install.ps1"
  grep -Fq 'windows-x64' "$repo/install.ps1"
}

@test "Windows installer adds Scoop and the PowerShell modules" {
  grep -Fq 'get.scoop.sh' "$repo/install.ps1"
  grep -Fq 'Install-Module' "$repo/install.ps1"
  for module in PSReadLine z PSFzf Terminal-Icons; do
    grep -Fq "'$module'" "$repo/install.ps1" || return 1
  done
  grep -Fq 'Import-Module PSFzf' "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1"
  grep -Fq 'Import-Module Terminal-Icons' "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1"
  grep -Fq 'Import-Module z' "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1"
  grep -qx 'junegunn.fzf' "$repo/manifests/winget-packages.txt"
}
