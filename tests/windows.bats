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
  [ -s "$repo/manifests/winget.json" ]
  grep -q '^Git.Git$' "$repo/manifests/winget-packages.txt"
  grep -q '^Microsoft.PowerShell$' "$repo/manifests/winget-packages.txt"
  grep -Fq 'manifests/winget-packages.txt' "$repo/install.ps1"
}

@test "Windows JSON manifests are generated, valid and match their sources" {
  [ -s "$repo/manifests/winget.json" ]
  [ -s "$repo/manifests/scoop.json" ]
  [ -s "$repo/manifests/sources/scoop-apps.txt" ]
  grep -Fq 'manifests/scoop.json' "$repo/install.ps1"
  grep -Fq 'scoop import' "$repo/install.ps1"

  run python3 - "$repo" <<'PY'
import json
import re
import sys
from pathlib import Path

repo = Path(sys.argv[1])


def entries(path: Path) -> list[str]:
    result = []
    for line in path.read_text().splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        stripped = re.sub(r"\s+#\s+@profiles:.*$", "", stripped)
        result.append(stripped.strip())
    return result


winget_text = (repo / "manifests/winget.json").read_text()
winget = json.loads(winget_text)
assert winget["$schema"] == "https://aka.ms/winget-packages.schema.1.0.json"
assert winget["WinGetVersion"] == "1.0.0"
assert len(winget["Sources"]) == 1
source = winget["Sources"][0]
details = source["SourceDetails"]
assert details["Name"] == "winget"
assert details["Identifier"] == "Microsoft.Winget.Source_8wekyb3d8bbwe"
assert details["Type"] == "Microsoft.PreIndexed.Package"
assert details["Argument"] == "https://cdn.winget.microsoft.com/cache"
winget_ids = [package["Id"] for package in source["Packages"]]
assert winget_ids == entries(repo / "manifests/winget-packages.txt")
assert "Git.Git" in winget_ids and "junegunn.fzf" in winget_ids
assert all(set(package) == {"Id"} for package in source["Packages"])
assert '        { "Id": "Git.Git" },' in winget_text
assert '        { "Id": "junegunn.fzf" }\n' in winget_text

scoop_text = (repo / "manifests/scoop.json").read_text()
scoop = json.loads(scoop_text)
assert scoop["buckets"] == [
    {"Name": "main", "Source": "https://github.com/ScoopInstaller/Main"}
]
scoop_names = [app["Name"] for app in scoop["apps"]]
assert scoop_names == entries(repo / "manifests/sources/scoop-apps.txt")
assert len(scoop_names) == len(set(scoop_names))
assert all(app == {"Name": name, "Source": "main"} for name, app in zip(scoop_names, scoop["apps"]))
assert '    { "Name": "starship", "Source": "main" },' in scoop_text
assert '"Info"' not in scoop_text
for required in ("starship", "zoxide", "direnv", "atuin", "bat", "fd", "ripgrep", "jq"):
    assert required in scoop_names, required
assert "junegunn.fzf" in winget_ids  # fzf stays in winget for PSFzf
assert "fzf" not in scoop_names  # no duplicate with winget
PY
  [ "$status" -eq 0 ]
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

@test "Windows doctor validates the deployed profile markers" {
  command -v pwsh >/dev/null || skip "pwsh is not installed"
  local_home="$BATS_TEST_TMPDIR/win-home"
  mkdir -p "$local_home/.config/powershell" "$local_home/Documents/PowerShell"
  cat >"$local_home/.config/powershell/Microsoft.PowerShell_profile.ps1" <<'PS1'
Write-Output 'PS_PROFILE_LOADED'
if ($env:XDG_CONFIG_HOME -eq (Join-Path $env:HOME '.config')) { Write-Output 'XDG_OK' }
Set-Alias gs Get-ChildItem
PS1
  : >"$local_home/Documents/PowerShell/Microsoft.PowerShell_profile.ps1"
  run env HOME="$local_home" USERPROFILE="$local_home" \
    XDG_CONFIG_HOME="$local_home/.config" \
    pwsh -NoProfile -File "$repo/scripts/windows-doctor.ps1"
  [ "$status" -eq 0 ]
  [[ "$output" == *"windows-doctor: OK"* ]]
}
