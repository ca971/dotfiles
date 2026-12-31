# ═══════════════════════════════════════════════════════════════════════════
# @file        home/Documents/PowerShell/Microsoft.PowerShell_profile.ps1
# @description Native Windows PowerShell profile loader. Sets the XDG-style
#              environment expected by the shared profile and dot-sources it.
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         home/dot_config/powershell/Microsoft.PowerShell_profile.ps1
# ═══════════════════════════════════════════════════════════════════════════

if ([string]::IsNullOrWhiteSpace($env:HOME)) {
    $env:HOME = $env:USERPROFILE
}
if ([string]::IsNullOrWhiteSpace($env:DOTFILES_DIR)) {
    $env:DOTFILES_DIR = Join-Path $env:HOME 'dev/src/github.com/ca971/dotfiles'
}
if ([string]::IsNullOrWhiteSpace($env:XDG_CONFIG_HOME)) {
    $env:XDG_CONFIG_HOME = Join-Path $env:HOME '.config'
}

$__dotfilesSharedProfile = Join-Path $env:XDG_CONFIG_HOME 'powershell/Microsoft.PowerShell_profile.ps1'
if (Test-Path -LiteralPath $__dotfilesSharedProfile -PathType Leaf) {
    . $__dotfilesSharedProfile
}
