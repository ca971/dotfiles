# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/Microsoft.PowerShell_profile.ps1
# @description PowerShell 7 interactive profile: generated environment, PATH,
#              prompt, history, completions and guarded tool hooks.
# @author      ca971
# @license     MIT
# @since       2026-12-20
# @see         docs/SHELLS.md, scripts/generate.py
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_PROFILE_LOADED) { return }
$global:__DOTFILES_POWERSHELL_PROFILE_LOADED = $true

if ([string]::IsNullOrWhiteSpace($env:DOTFILES_DIR)) {
    $env:DOTFILES_DIR = Join-Path $HOME 'dev/src/github.com/ca971/dotfiles'
}

. (Join-Path $PSScriptRoot 'generated/env.ps1')

# dotfiles env vault (dot-secrets) — session cache, age-encrypted at rest.
$__dotfilesDotSecrets = Join-Path $HOME '.local/bin/dot-secrets'
if (Test-Path -LiteralPath $__dotfilesDotSecrets -PathType Leaf) {
    try {
        $__dotfilesVaultJson = & $__dotfilesDotSecrets export --shell json 2>$null
        if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($__dotfilesVaultJson)) {
            $__dotfilesVaultValues = $__dotfilesVaultJson | ConvertFrom-Json
            foreach ($__dotfilesVaultProperty in $__dotfilesVaultValues.PSObject.Properties) {
                [Environment]::SetEnvironmentVariable($__dotfilesVaultProperty.Name, [string]$__dotfilesVaultProperty.Value, 'Process')
            }
        }
    } catch { }
}

# Machine-local exported variables live outside Git (local/ is gitignored).
# Only exported names are imported; the canonical environment above is native.
$__dotfilesLocalEnv = Join-Path $env:DOTFILES_DIR 'local/local.env'
if ((Test-Path -LiteralPath $__dotfilesLocalEnv -PathType Leaf) -and
    (Get-Command bash -ErrorAction SilentlyContinue) -and
    (Get-Command python3 -ErrorAction SilentlyContinue)) {
    try {
        $__dotfilesLocalJson = & bash --noprofile --norc -c 'source "$1" || exit 1; exec python3 "$2" "$1"' _ $__dotfilesLocalEnv (Join-Path $env:DOTFILES_DIR 'scripts/print-env-json.py') 2>$null | Out-String
        if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($__dotfilesLocalJson)) {
            $__dotfilesLocalValues = $__dotfilesLocalJson | ConvertFrom-Json
            foreach ($__dotfilesProperty in $__dotfilesLocalValues.PSObject.Properties) {
                [Environment]::SetEnvironmentVariable($__dotfilesProperty.Name, [string]$__dotfilesProperty.Value, 'Process')
            }
        }
    } catch { }
}

if ([string]::IsNullOrWhiteSpace($env:HOMEBREW_PREFIX)) {
    foreach ($__dotfilesBrew in @('/opt/homebrew', '/home/linuxbrew/.linuxbrew', '/usr/local')) {
        if (Test-Path -LiteralPath (Join-Path $__dotfilesBrew 'bin/brew') -PathType Leaf) {
            $env:HOMEBREW_PREFIX = $__dotfilesBrew
            break
        }
    }
}

. (Join-Path $PSScriptRoot 'generated/path-candidates.ps1')

$__dotfilesMiseRoot = Join-Path $env:XDG_DATA_HOME 'mise'
$__dotfilesMiseRootComparable = $__dotfilesMiseRoot.Replace('\', '/').TrimEnd('/')
$__dotfilesMiseShimsComparable = (Join-Path $__dotfilesMiseRoot 'shims').Replace('\', '/')
$__dotfilesNewPath = [System.Collections.Generic.List[string]]::new()
$__dotfilesIncoming = @($__dotfilesPathCandidates) + @($env:PATH -split [IO.Path]::PathSeparator)
foreach ($__dotfilesCandidate in $__dotfilesIncoming) {
    if ([string]::IsNullOrWhiteSpace($__dotfilesCandidate)) { continue }
    if (-not [IO.Path]::IsPathRooted($__dotfilesCandidate)) { continue }
    if (-not (Test-Path -LiteralPath $__dotfilesCandidate -PathType Container)) { continue }
    $__dotfilesCandidate = $__dotfilesCandidate.TrimEnd('/')
    if (-not $__dotfilesCandidate) { continue }
    $__dotfilesComparable = $__dotfilesCandidate.Replace('\', '/')
    if ($__dotfilesComparable -like '*/mise/installs/*' -or
        $__dotfilesComparable -like '*/mise/rust-proxies/*') { continue }
    if ($__dotfilesComparable.StartsWith($__dotfilesMiseRootComparable + '/') -and
        $__dotfilesComparable -ne $__dotfilesMiseShimsComparable) { continue }
    if ($__dotfilesNewPath -notcontains $__dotfilesCandidate) {
        $__dotfilesNewPath.Add($__dotfilesCandidate)
    }
}
$env:PATH = $__dotfilesNewPath -join [IO.Path]::PathSeparator

function Update-DotfilesStarshipTheme {
    if (-not (Get-Command sh -ErrorAction SilentlyContinue)) { return }
    $scriptPath = Join-Path $env:DOTFILES_DIR 'themes/starship-selector.sh'
    $theme = (& sh $scriptPath '--print-theme' 2>$null | Out-String).Trim()
    if ([string]::IsNullOrWhiteSpace($theme)) {
        $theme = 'powerline'
    }
    $configPath = (& sh $scriptPath '--print-config' 2>$null | Out-String).Trim()
    if ([string]::IsNullOrWhiteSpace($configPath) -or
        -not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
        $theme = 'powerline'
        $configPath = Join-Path $env:DOTFILES_DIR 'themes/starship-powerline.toml'
    }
    $env:STARSHIP_THEME = $theme
    $env:STARSHIP_CONFIG = $configPath
}

if (Get-Command Set-PSReadLineOption -ErrorAction SilentlyContinue) {
    $__dotfilesHistoryDir = Join-Path $env:XDG_STATE_HOME 'powershell'
    if (-not (Test-Path -LiteralPath $__dotfilesHistoryDir -PathType Container)) {
        New-Item -ItemType Directory -Force -Path $__dotfilesHistoryDir | Out-Null
    }
    Set-PSReadLineOption -HistorySavePath (Join-Path $__dotfilesHistoryDir 'ConsoleHost_history.txt') `
        -MaximumHistoryCount 100000 -HistoryNoDuplicates -HistorySaveStyle SaveIncrementally `
        -EditMode Emacs -PredictionSource HistoryAndPlugin
    if ([Console]::WindowWidth -ge 50 -and [Console]::WindowHeight -ge 5) {
        Set-PSReadLineOption -PredictionViewStyle ListView
    }
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
}

# ── PSFzf, Terminal-Icons, z (installed by install.ps1) ──────────────────────
if (Get-Module -ListAvailable -Name PSFzf) {
    try {
        Import-Module PSFzf -ErrorAction Stop
        Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
    }
    catch { }
}
if (Get-Module -ListAvailable -Name Terminal-Icons) {
    try { Import-Module Terminal-Icons -ErrorAction Stop } catch { }
}
if (Get-Module -ListAvailable -Name z) {
    try { Import-Module z -ErrorAction Stop } catch { }
}

$__dotfilesToolCacheDir = Join-Path $env:XDG_CACHE_HOME 'dotfiles/powershell'
if (-not (Test-Path -LiteralPath $__dotfilesToolCacheDir -PathType Container)) {
    New-Item -ItemType Directory -Force -Path $__dotfilesToolCacheDir | Out-Null
}
$__dotfilesToolInit = Join-Path $__dotfilesToolCacheDir 'tool-inits.ps1'
$__dotfilesToolStampFile = Join-Path $__dotfilesToolCacheDir 'tool-inits.stamp'
$__dotfilesToolStamp = "dotfiles-powershell-tool-init-v1`n" + (@('starship', 'zoxide', 'direnv', 'atuin') | ForEach-Object {
    $__dotfilesToolCommand = Get-Command $_ -ErrorAction SilentlyContinue
    if ($__dotfilesToolCommand) { "$_=$($__dotfilesToolCommand.Source)" }
    else { "$_=" }
}) -join "`n"
$__dotfilesCachedToolStamp = if (Test-Path -LiteralPath $__dotfilesToolStampFile -PathType Leaf) {
    (Get-Content -Raw -LiteralPath $__dotfilesToolStampFile).TrimEnd()
} else { '' }
# The stamp only carries the mise shim path, which does not change when mise
# upgrades a tool; the cached init embeds the resolved versioned path. Compare
# the shim mtime with the cache like zsh does (`-nt`) so an upgrade refreshes.
$__dotfilesToolInitTime = if (Test-Path -LiteralPath $__dotfilesToolInit -PathType Leaf) {
    (Get-Item -LiteralPath $__dotfilesToolInit).LastWriteTimeUtc
} else { [datetime]::MinValue }
$__dotfilesToolStale = $false
foreach ($__dotfilesToolName in @('starship', 'zoxide', 'direnv', 'atuin')) {
    $__dotfilesToolCommand = Get-Command $__dotfilesToolName -ErrorAction SilentlyContinue
    if ($__dotfilesToolCommand -and $__dotfilesToolCommand.Source) {
        $__dotfilesToolItem = Get-Item -LiteralPath $__dotfilesToolCommand.Source -ErrorAction SilentlyContinue
        if ($__dotfilesToolItem -and $__dotfilesToolItem.LastWriteTimeUtc -gt $__dotfilesToolInitTime) { $__dotfilesToolStale = $true }
    }
}
if ($__dotfilesToolStamp -ne $__dotfilesCachedToolStamp -or $__dotfilesToolStale -or
    -not (Test-Path -LiteralPath $__dotfilesToolInit -PathType Leaf)) {
    $__dotfilesInitParts = [System.Collections.Generic.List[string]]::new()
    if (Get-Command direnv -ErrorAction SilentlyContinue) {
        try { [void]$__dotfilesInitParts.Add((& direnv hook pwsh | Out-String)) } catch { }
    }
    if (Get-Command starship -ErrorAction SilentlyContinue) {
        try { [void]$__dotfilesInitParts.Add((& starship init powershell --print-full-init | Out-String)) } catch { }
    }
    if (Get-Command zoxide -ErrorAction SilentlyContinue) {
        try { [void]$__dotfilesInitParts.Add((& zoxide init powershell --cmd cd | Out-String)) } catch { }
    }
    if (Get-Command atuin -ErrorAction SilentlyContinue) {
        try { [void]$__dotfilesInitParts.Add((& atuin init powershell --disable-up-arrow | Out-String)) } catch { }
    }
    $__dotfilesInitParts -join "`n" | Set-Content -LiteralPath $__dotfilesToolInit -Encoding utf8
    Set-Content -LiteralPath $__dotfilesToolStampFile -Value $__dotfilesToolStamp -NoNewline -Encoding utf8
}
if (Test-Path -LiteralPath $__dotfilesToolInit -PathType Leaf) {
    . $__dotfilesToolInit
}

$__dotfilesAliasModuleRoot = Join-Path $env:XDG_DATA_HOME 'powershell/Modules'
if ($env:PSModulePath -notlike "*$__dotfilesAliasModuleRoot*") {
    $env:PSModulePath = $__dotfilesAliasModuleRoot + [IO.Path]::PathSeparator + $env:PSModulePath
}
$__dotfilesAliasManifest = Join-Path $__dotfilesAliasModuleRoot 'DotfilesAliases/DotfilesAliases.psd1'
if (Test-Path -LiteralPath $__dotfilesAliasManifest -PathType Leaf) {
    $__dotfilesAliasData = Import-PowerShellDataFile -LiteralPath $__dotfilesAliasManifest
    $__dotfilesAliasNames = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($__dotfilesAliasName in $__dotfilesAliasData.FunctionsToExport) {
        [void]$__dotfilesAliasNames.Add($__dotfilesAliasName)
    }
    Get-Alias | Where-Object { $__dotfilesAliasNames.Contains($_.Name) } |
        Remove-Item -Force -ErrorAction SilentlyContinue
    foreach ($__dotfilesAliasName in $__dotfilesAliasData.FunctionsToExport) {
        Set-Alias -Name $__dotfilesAliasName -Value "DotfilesAliases\$__dotfilesAliasName" `
            -Force -Scope Global
    }
}

# ── Complex aliases and helper subset (hand-written PowerShell ports) ───────
$__dotfilesComplexAliases = Join-Path $PSScriptRoot 'complex-aliases.ps1'
if (Test-Path -LiteralPath $__dotfilesComplexAliases -PathType Leaf) {
    . $__dotfilesComplexAliases
}
$__dotfilesHelpers = Join-Path $PSScriptRoot 'helpers.ps1'
if (Test-Path -LiteralPath $__dotfilesHelpers -PathType Leaf) {
    . $__dotfilesHelpers
}

# Extended helper library (docker, kubernetes, network, file-ops, system,
# git, archive, navigation, power-user, tmux, update, completion, interactive)
# ported from the zsh/fish helpers.
foreach ($__dotfilesHelperFile in @(
        'helpers-docker.ps1', 'helpers-kubernetes.ps1', 'helpers-network.ps1',
        'helpers-fileops.ps1', 'helpers-system.ps1', 'helpers-git.ps1',
        'helpers-archive.ps1', 'helpers-navigation.ps1', 'helpers-poweruser.ps1', 'helpers-tmux.ps1',
        'helpers-update.ps1', 'helpers-completion.ps1', 'helpers-interactive.ps1')) {
    $__dotfilesHelperPath = Join-Path $PSScriptRoot $__dotfilesHelperFile
    if (Test-Path -LiteralPath $__dotfilesHelperPath -PathType Leaf) {
        . $__dotfilesHelperPath
    }
}

$__dotfilesLocalProfile = Join-Path $env:DOTFILES_DIR 'local/local.ps1'
if (Test-Path -LiteralPath $__dotfilesLocalProfile -PathType Leaf) {
    . $__dotfilesLocalProfile
}
Update-DotfilesStarshipTheme
