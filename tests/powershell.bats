#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/powershell.bats
# @description Bats checks for the PowerShell 7 profile, generated files and
#              lazy alias module.
# @author      ca971
# @license     MIT
# @since       2026-12-20
# @see         docs/SHELLS.md, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "PowerShell profile and generated files parse cleanly" {
  command -v pwsh >/dev/null || skip "pwsh is not installed"
  pwsh_bin=$(command -v pwsh)
  for file in \
    "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1" \
    "$repo/home/dot_config/powershell/generated/env.ps1" \
    "$repo/home/dot_config/powershell/generated/path-candidates.ps1" \
    "$repo/home/dot_local/share/powershell/Modules/DotfilesAliases/DotfilesAliases.psm1" \
    "$repo/home/dot_config/powershell/complex-aliases.ps1" \
    "$repo/home/dot_config/powershell/helpers.ps1" \
    "$repo/home/dot_config/powershell/helpers-docker.ps1" \
    "$repo/home/dot_config/powershell/helpers-kubernetes.ps1" \
    "$repo/home/dot_config/powershell/helpers-network.ps1" \
    "$repo/home/dot_config/powershell/helpers-fileops.ps1" \
    "$repo/home/dot_config/powershell/helpers-system.ps1" \
    "$repo/home/dot_config/powershell/helpers-git.ps1" \
    "$repo/home/dot_config/powershell/helpers-archive.ps1" \
    "$repo/home/dot_config/powershell/helpers-navigation.ps1" \
    "$repo/home/dot_config/powershell/helpers-poweruser.ps1" \
    "$repo/home/dot_config/powershell/helpers-tmux.ps1" \
    "$repo/home/dot_config/powershell/helpers-update.ps1" \
    "$repo/home/dot_config/powershell/helpers-completion.ps1" \
    "$repo/home/dot_config/powershell/helpers-interactive.ps1"; do
    run env FILE="$file" "$pwsh_bin" -NoLogo -NoProfile -Command '
      $tokens = $null
      $errors = $null
      [System.Management.Automation.Language.Parser]::ParseFile($env:FILE, [ref]$tokens, [ref]$errors) | Out-Null
      if ($errors.Count) {
        $errors | ForEach-Object { Write-Output $_.Message }
        exit 1
      }
    '
    [ "$status" -eq 0 ]
  done

  run env FILE="$repo/home/dot_local/share/powershell/Modules/DotfilesAliases/DotfilesAliases.psd1" \
    "$pwsh_bin" -NoLogo -NoProfile -Command '
      $module = Import-PowerShellDataFile -LiteralPath $env:FILE
      if ($module.FunctionsToExport.Count -lt 250) { exit 1 }
      Write-Output $module.ModuleVersion
    '
  [ "$status" -eq 0 ]
  [[ "$output" == *"1.0.0"* ]]
}

@test "PowerShell loads the profile in an isolated HOME and lazily loads aliases" {
  command -v pwsh >/dev/null || skip "pwsh is not installed"
  pwsh_bin=$(command -v pwsh)
  run env -u BAT_THEME -u GPG_TTY TERM=xterm-256color DOTFILES_DIR="$repo" \
    "$pwsh_bin" -NoLogo -Command '
      if ($env:BAT_THEME -ne "Catppuccin Mocha") { exit 10 }
      if ((Get-Command gs).CommandType -ne "Alias") { exit 11 }
      if (Get-Module DotfilesAliases) { exit 12 }
      $null = gs 2>$null
      if (-not (Get-Module DotfilesAliases)) { exit 13 }
      if ((Get-Command gs).CommandType -ne "Function") { exit 14 }
      if ($env:PATH -like "*mise/installs*") { exit 15 }
      if (Get-Command eza -ErrorAction SilentlyContinue) {
          if ((Get-Command ls).CommandType -ne "Function") { exit 16 }
          if ((Get-Command ls).Definition -match "--total-size") { exit 17 }
      }
      Write-Output "PS_SMOKE_OK"
    '
  [ "$status" -eq 0 ]
  [[ "$output" == *"PS_SMOKE_OK"* ]]
  [[ "$output" != *"Error"* ]]
  [ -f "$XDG_CACHE_HOME/dotfiles/powershell/tool-inits.ps1" ]
}

@test "PowerShell complex aliases and helper subset are wired" {
  command -v pwsh >/dev/null || skip "pwsh is not installed"
  [ -f "$repo/home/dot_config/powershell/complex-aliases.ps1" ]
  [ -f "$repo/home/dot_config/powershell/helpers.ps1" ]
  grep -Fq 'complex-aliases.ps1' "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1"
  grep -Fq 'helpers.ps1' "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1"
  run pwsh -NoLogo -NoProfile -Command ". '$repo/home/dot_config/powershell/helpers.ps1'; lowercase HELLO"
  [ "$status" -eq 0 ]
  [ "$output" = hello ]
}

@test "PowerShell extended helper library is wired" {
  for f in docker kubernetes network fileops system git archive navigation; do
    [ -f "$repo/home/dot_config/powershell/helpers-$f.ps1" ] || return 1
    grep -Fq "helpers-$f.ps1" "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1" || return 1
  done
}

@test "PowerShell power-user and tmux helpers are wired" {
  for f in poweruser tmux; do
    [ -f "$repo/home/dot_config/powershell/helpers-$f.ps1" ] || return 1
    grep -Fq "helpers-$f.ps1" "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1" || return 1
  done
}

@test "PowerShell last gaps: update orchestrator, interactive hooks and completion are wired" {
  for f in update interactive completion; do
    [ -f "$repo/home/dot_config/powershell/helpers-$f.ps1" ] || return 1
    grep -Fq "helpers-$f.ps1" "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1" || return 1
  done
}

@test "PowerShell tool-init cache refreshes when a tool shim is newer" {
  command -v pwsh >/dev/null || skip "pwsh is not installed"
  command -v starship >/dev/null || skip "starship is not installed"
  cache="$XDG_CACHE_HOME/dotfiles/powershell/tool-inits.ps1"
  starship_dir=$(dirname "$(command -v starship)")
  run env PATH="$starship_dir:$PATH" DOTFILES_DIR="$repo" pwsh -NoLogo -Command 'Write-Output ok'
  [ "$status" -eq 0 ]
  [ -f "$cache" ]
  marker="$tmp/tool-init-marker"
  : > "$marker"
  touch -t 200001010000 "$cache"
  ! [ "$cache" -nt "$marker" ]
  run env PATH="$starship_dir:$PATH" DOTFILES_DIR="$repo" pwsh -NoLogo -Command '
    $c = Get-Command starship -ErrorAction SilentlyContinue
    Write-Output "DIAG type=$($c.CommandType) src=$($c.Source)"
    if ($c) { $f = Get-Item -LiteralPath $c.Source -ErrorAction SilentlyContinue; Write-Output "DIAG mt=$($f.LastWriteTimeUtc)" }
    $i = Get-Item -LiteralPath (Join-Path $env:XDG_CACHE_HOME "dotfiles/powershell/tool-inits.ps1") -ErrorAction SilentlyContinue
    Write-Output "DIAG cache=$($i.LastWriteTimeUtc)"
    Write-Output "DIAG stamp=$(Get-Content -Raw -LiteralPath (Join-Path $env:XDG_CACHE_HOME "dotfiles/powershell/tool-inits.stamp") -ErrorAction SilentlyContinue)"
    Write-Output refreshed'
  echo "$output"
  [ "$status" -eq 0 ]
  [ "$cache" -nt "$marker" ]
}
