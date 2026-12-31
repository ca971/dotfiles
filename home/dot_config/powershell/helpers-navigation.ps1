# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-navigation.ps1
# @description PowerShell 7 port of the navigation helpers
#              (functions/navigation.zsh and home/dot_config/fish/functions/*.fish):
#              project jumping, parent-directory search, directory stack and
#              fuzzy directory navigation.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/navigation.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_NAVIGATION_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_NAVIGATION_LOADED = $true

# ── Project navigation ──────────────────────────────────────────────────────

# Jump to a project directory via fzf selection.
function proj {
    [CmdletBinding()]
    param()

    $projectDirs = @(
        (Join-Path $HOME 'dev'), (Join-Path $HOME 'dev' 'src'), (Join-Path $HOME 'projects'),
        (Join-Path $HOME 'Dev'), (Join-Path $HOME 'dev'),
        (Join-Path $HOME 'Code'), (Join-Path $HOME 'code'),
        (Join-Path $HOME 'Work'), (Join-Path $HOME 'work'),
        (Join-Path $HOME 'src'), (Join-Path $HOME 'repos')
    )
    $existing = @($projectDirs | Where-Object { Test-Path -LiteralPath $_ -PathType Container })

    if ($existing.Count -eq 0) {
        Write-Error 'No project directories found'
        return
    }

    $fzf = Get-Command fzf -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $fzf) {
        Write-Error 'fzf required for interactive project selection'
        return
    }

    $projects = @(
        foreach ($dir in $existing) {
            Get-ChildItem -LiteralPath $dir -Directory -Force -Depth 5 -Filter '.git' -ErrorAction SilentlyContinue |
                ForEach-Object { $_.Parent.FullName }
        }
    ) | Sort-Object -Unique

    if ($projects.Count -eq 0) { return }

    $selected = $projects | & $fzf.Source --header '📂 Select project' `
        --preview 'eza --icons --tree --level=1 --color=always {} 2>/dev/null || ls -la {}' `
        --preview-window 'right:40%'

    if ($selected) { Set-Location -LiteralPath $selected }
}

# Create a new project directory with the standard structure.
function mkproj {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Name,
        [Parameter(Position = 1)]
        [string]$BaseDir
    )

    if ([string]::IsNullOrWhiteSpace($Name)) {
        Write-Error 'usage: mkproj <project-name> [base-dir]'
        return
    }
    if ([string]::IsNullOrWhiteSpace($BaseDir)) { $BaseDir = Join-Path $HOME 'dev' 'src' }

    $projectDir = Join-Path $BaseDir $Name
    foreach ($sub in @('src', 'docs', 'tests', 'scripts')) {
        New-Item -ItemType Directory -Force -Path (Join-Path $projectDir $sub) | Out-Null
    }
    Set-Location -LiteralPath $projectDir

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($git) {
        & $git.Source init
        Set-Content -LiteralPath (Join-Path $projectDir 'README.md') -Encoding utf8 `
            -Value @("# $Name", '', '## Getting Started')
        & $git.Source add README.md
        & $git.Source commit -m 'chore: initial commit'
    }

    Write-Output "Project created: $projectDir"
}

# ── Smart directory navigation ──────────────────────────────────────────────

# Navigate up to a parent directory with the given name.
function upfind {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Name
    )

    if ([string]::IsNullOrWhiteSpace($Name)) {
        Write-Error 'usage: upfind <dir-name>'
        return
    }

    $dir = (Get-Location).Path
    $root = [System.IO.Path]::GetPathRoot($dir)

    while ($dir -and $dir -ne $root) {
        if ((Split-Path -Leaf $dir) -eq $Name) {
            Set-Location -LiteralPath $dir
            return
        }
        $parent = Split-Path -Parent $dir
        if ([string]::IsNullOrEmpty($parent) -or $parent -eq $dir) { break }
        $dir = $parent
    }

    Write-Error "Directory not found in parents: $Name"
}

# Navigate to the Git root directory.
function cdroot {
    [CmdletBinding()]
    param()

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($git) {
        $root = & $git.Source rev-parse --show-toplevel 2>$null | Select-Object -First 1
        if (-not [string]::IsNullOrWhiteSpace($root)) {
            Set-Location -LiteralPath $root
            return
        }
    }

    Write-Error 'Not inside a Git repository'
}

# Go back N directories (default: 1).
function back {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [int]$Count = 1
    )

    $path = ('../' * $Count) -join ''
    Set-Location -LiteralPath $path
}

# ── Directory stack ─────────────────────────────────────────────────────────

# Show the PowerShell location stack with fzf selection.
function dstack {
    [CmdletBinding()]
    param()

    $entries = @((Get-Location).Path)
    $stack = @(Get-Location -Stack -ErrorAction SilentlyContinue)
    if ($stack.Count -gt 0) {
        $entries += @($stack | ForEach-Object { $_.Path })
    }

    $fzf = Get-Command fzf -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $fzf) {
        for ($i = 0; $i -lt $entries.Count; $i++) {
            Write-Output ("{0}`t{1}" -f $i, $entries[$i])
        }
        return
    }

    $selected = $entries | & $fzf.Source --header '📚 Directory stack' `
        --preview 'eza --icons --tree --level=1 --color=always {} 2>/dev/null || ls {}'

    if ($selected) { Set-Location -LiteralPath $selected }
}

# ── Fuzzy navigation ────────────────────────────────────────────────────────

# Fuzzy cd — type a partial directory name and jump to it.
function fcd {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Query = '',
        [Parameter(Position = 1)]
        [string]$Directory = '.'
    )

    if ($null -eq $Query) { $Query = '' }
    if ([string]::IsNullOrWhiteSpace($Directory)) { $Directory = '.' }

    $fzf = Get-Command fzf -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $fzf) {
        Write-Error 'fzf required for fuzzy cd'
        return
    }

    $fd = Get-Command fd -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($fd) {
        $candidates = @(& $fd.Source --type d --hidden --follow --exclude .git --max-depth 5 . $Directory 2>$null)
        $selected = $candidates | & $fzf.Source "--query=$Query" --header '📂 Fuzzy cd' `
            --preview 'eza --icons --tree --level=1 --color=always {} 2>/dev/null || ls {}'
    } else {
        $find = Get-Command find -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($find) {
            $candidates = @(& $find.Source $Directory -type d -maxdepth 5 2>$null)
        } else {
            $candidates = @(Get-ChildItem -LiteralPath $Directory -Directory -Recurse -Depth 5 -Force -ErrorAction SilentlyContinue |
                ForEach-Object { $_.FullName })
        }
        $selected = $candidates | & $fzf.Source "--query=$Query" --header '📂 Fuzzy cd'
    }

    if ($selected) { Set-Location -LiteralPath $selected }
}

# Open a recent directory from zoxide (or the location stack) via fzf.
function recent {
    [CmdletBinding()]
    param()

    $entries = @((Get-Location).Path)
    $stack = @(Get-Location -Stack -ErrorAction SilentlyContinue)
    if ($stack.Count -gt 0) {
        $entries += @($stack | ForEach-Object { $_.Path })
    }

    $fzf = Get-Command fzf -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $fzf) {
        $limit = [Math]::Min(20, $entries.Count)
        for ($i = 0; $i -lt $limit; $i++) {
            Write-Output ("{0}`t{1}" -f $i, $entries[$i])
        }
        return
    }

    $zoxide = Get-Command zoxide -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($zoxide) {
        $directories = @(& $zoxide.Source query --list --score 2>$null | ForEach-Object {
                if ($_ -match '^\s*\S+\s+(.+)$') { $Matches[1] }
            })
        if ($directories.Count -gt 0) {
            $selected = $directories | & $fzf.Source --header '🕐 Recent directories' `
                --preview 'eza --icons --tree --level=1 --color=always {} 2>/dev/null || ls {}'
            if ($selected) { Set-Location -LiteralPath $selected }
        }
        return
    }

    dstack
}
