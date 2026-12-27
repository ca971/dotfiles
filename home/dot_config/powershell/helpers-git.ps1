# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-git.ps1
# @description PowerShell 7 port of the advanced Git helpers
#              (functions/git-helpers.zsh and home/dot_config/fish/functions/*.fish):
#              interactive staging, hard reset, worktrees, fixups, activity
#              and repository statistics.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/git-helpers.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_GIT_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_GIT_LOADED = $true

# ── Interactive staging ─────────────────────────────────────────────────────

# Interactive file stager — select changed files via fzf to stage.
function git-stage {
    [CmdletBinding()]
    param()

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) {
        Write-Error 'git-stage: git is required.'
        return
    }

    $fzf = Get-Command fzf -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $fzf) {
        & $git.Source add -p
        return
    }

    $changed = @(& $git.Source diff --name-only --diff-filter=ACMR 2>$null | Where-Object { $_ -ne '' })
    $untracked = @(& $git.Source ls-files --others --exclude-standard 2>$null | Where-Object { $_ -ne '' })
    $all = @($changed + $untracked | Sort-Object -Unique)

    if ($all.Count -eq 0) {
        Write-Output 'No changes to stage'
        return
    }

    $selected = @($all | & $fzf.Source --multi `
        --header '📝 Select files to stage (Tab to multi-select)' `
        --preview 'git diff --color=always -- {} 2>/dev/null || bat --color=always -- {} 2>/dev/null || cat -- {}' `
        --preview-window 'right:60%:wrap' |
        Where-Object { $_ -ne '' })

    if ($selected.Count -gt 0) {
        & $git.Source add -- @selected
        Write-Output "Staged $($selected.Count) files"
        & $git.Source status --short
    }
}

# ── Destructive operations ──────────────────────────────────────────────────

# Hard-reset the current branch after showing context and confirming.
function grhh {
    [CmdletBinding()]
    param()

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) {
        Write-Error 'Not in a git repository'
        return
    }

    $branch = & $git.Source rev-parse --abbrev-ref HEAD 2>$null | Select-Object -First 1
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($branch)) {
        Write-Error 'Not in a git repository'
        return
    }
    $commit = & $git.Source rev-parse --short HEAD 2>$null | Select-Object -First 1
    if ([string]::IsNullOrWhiteSpace($commit)) { $commit = 'unknown' }

    Write-Output ''
    Write-Output "  ⚠️  Hard reset: $branch at $commit"
    Write-Output '  This discards staged and unstaged changes to tracked files.'
    Write-Output '  Untracked files are left alone.'
    Write-Output ''
    & $git.Source status --short --branch

    if (-not (confirm "Discard all tracked changes and reset $branch to $commit?")) {
        Write-Output 'Hard reset cancelled'
        return
    }

    & $git.Source reset --hard HEAD
}

# ── Worktree management ─────────────────────────────────────────────────────

# Create a Git worktree for a branch (parallel development).
function git-wt-add {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Branch,
        [Parameter(Position = 1)]
        [string]$WorktreePath
    )

    if ([string]::IsNullOrWhiteSpace($Branch)) {
        Write-Error 'usage: git-wt-add <branch> [path]'
        return
    }
    if ([string]::IsNullOrWhiteSpace($WorktreePath)) { $WorktreePath = "../$Branch" }

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) {
        Write-Error 'git-wt-add: git is required.'
        return
    }

    & $git.Source show-ref --verify --quiet "refs/heads/$Branch" 2>$null
    if ($LASTEXITCODE -eq 0) {
        & $git.Source worktree add $WorktreePath $Branch
    } else {
        & $git.Source worktree add -b $Branch $WorktreePath
    }

    Write-Output "Worktree created: $Branch → $WorktreePath"
}

# Remove a Git worktree interactively (via fzf).
function git-wt-remove {
    [CmdletBinding()]
    param()

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) {
        Write-Error 'git-wt-remove: git is required.'
        return
    }

    $fzf = Get-Command fzf -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $fzf) {
        & $git.Source worktree list
        return
    }

    $worktrees = @(& $git.Source worktree list 2>$null | Where-Object { $_ -notmatch '\(bare\)' })
    if ($worktrees.Count -eq 0) { return }

    $selection = @($worktrees | & $fzf.Source --header '🌳 Select worktree to remove')
    if ($selection.Count -eq 0 -or [string]::IsNullOrWhiteSpace($selection[0])) { return }

    $worktree = ($selection[0] -split '\s+')[0]
    if (confirm "Remove worktree: $worktree?") {
        & $git.Source worktree remove $worktree
        Write-Output "Worktree removed: $worktree"
    }
}

# ── Commit utilities ────────────────────────────────────────────────────────

# Fixup a previous commit interactively (select via fzf).
function git-fixup {
    [CmdletBinding()]
    param()

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) {
        Write-Error 'git-fixup: git is required.'
        return
    }

    $fzf = Get-Command fzf -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $fzf) {
        Write-Error 'fzf required for interactive fixup'
        return
    }

    $selection = @(& $git.Source log --oneline -30 2>$null |
        & $fzf.Source --header '🔧 Select commit to fixup' --preview 'git show --color=always {1}')
    if ($selection.Count -eq 0 -or [string]::IsNullOrWhiteSpace($selection[0])) { return }

    $commit = ($selection[0] -split '\s+')[0]
    & $git.Source commit --fixup $commit
    Write-Output "Fixup commit created for: $commit"

    if (confirm 'Auto-squash now?') {
        & $git.Source rebase -i --autosquash "$commit^"
    }
}

# Show recent activity across all branches.
function git-recent {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Days = '7'
    )

    if ([string]::IsNullOrWhiteSpace($Days)) { $Days = '7' }

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) {
        Write-Error 'git-recent: git is required.'
        return
    }

    Write-Output ''
    Write-Output "  📋 Git activity (last $Days days)"
    Write-Output ''
    & $git.Source log --all --oneline --graph "--since=$Days days ago" '--format=%C(auto)%h %C(blue)%an %C(dim)%ar%C(auto)%d %s'
}

# Show a summary of changes between two refs.
function git-changelog {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$From,
        [Parameter(Position = 1)]
        [string]$To = 'HEAD'
    )

    if ([string]::IsNullOrWhiteSpace($From)) {
        Write-Error 'usage: git-changelog <from-ref> [to-ref]'
        return
    }
    if ([string]::IsNullOrWhiteSpace($To)) { $To = 'HEAD' }

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) {
        Write-Error 'git-changelog: git is required.'
        return
    }

    Write-Output ''
    Write-Output "  📝 Changelog: $From → $To"
    Write-Output ''
    & $git.Source log --oneline --no-merges "$From..$To" 2>$null | ForEach-Object { "  $_" }
}

# ── Repository analysis ─────────────────────────────────────────────────────

# Show the largest files tracked in Git history.
function git-largest-files {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Count = '10'
    )

    if ([string]::IsNullOrWhiteSpace($Count)) { $Count = '10' }
    if ($Count -notmatch '^\d+$') {
        Write-Error 'usage: git-largest-files [count]'
        return
    }

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) {
        Write-Error 'git-largest-files: git is required.'
        return
    }

    Write-Output ''
    Write-Output "  📊 Largest files in Git history (top $Count)"
    Write-Output ''

    $listing = @(
        & $git.Source rev-list --objects --all 2>$null |
            & $git.Source cat-file '--batch-check=%(objecttype) %(objectname) %(objectsize) %(rest)' 2>$null |
            Where-Object { $_ -match '^blob ' } |
            ForEach-Object {
                $parts = $_ -split ' ', 4
                if ($parts.Count -ge 3) {
                    [pscustomobject]@{
                        Size = [long]$parts[2]
                        Path = if ($parts.Count -ge 4) { $parts[3] } else { '' }
                    }
                }
            } |
            Sort-Object -Property Size -Descending |
            Select-Object -First ([int]$Count)
    )

    if ($listing.Count -eq 0) { return }

    $lines = @($listing | ForEach-Object { "{0} {1}" -f $_.Size, $_.Path })
    $numfmt = Get-Command numfmt -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($numfmt) {
        $lines | & $numfmt.Source --to=iec --field=1 2>$null
    } else {
        $lines
    }
}

# Show code frequency (total additions and deletions in the history).
function git-frequency {
    [CmdletBinding()]
    param()

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) {
        Write-Error 'git-frequency: git is required.'
        return
    }

    $added = [long]0
    $deleted = [long]0
    foreach ($line in @(& $git.Source log --format=format: --numstat 2>$null)) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $fields = $line -split '\s+'
        if ($fields.Count -ge 2 -and $fields[0] -match '^\d+$' -and $fields[1] -match '^\d+$') {
            $added += [long]$fields[0]
            $deleted += [long]$fields[1]
        }
    }

    $net = $added - $deleted
    $sign = if ($net -ge 0) { '+' } else { '' }
    Write-Output ("  Added: {0} lines" -f $added)
    Write-Output ("  Deleted: {0} lines" -f $deleted)
    Write-Output "  Net: $sign$net lines"
}
