# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/helpers-git.nu
# @description Nushell port of the Git workflow helpers (functions/git-helpers.zsh
#              and home/dot_config/fish/functions/*.fish): interactive staging,
#              worktrees, fixups and repository analysis.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/git-helpers.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

# ── Interactive staging ─────────────────────────────────────────────────────

# Interactive file stager — select changed files via FZF to stage.
def git-stage [] {
    if (which fzf | is-empty) {
        ^git add -p
        return
    }

    let changed = ((^git diff --name-only -z --diff-filter=ACMR | complete).stdout | split row (char nul) | where {|x| $x | is-not-empty })
    let untracked = ((^git ls-files -z --others --exclude-standard | complete).stdout | split row (char nul) | where {|x| $x | is-not-empty })
    let all = (($changed ++ $untracked) | sort)

    if ($all | is-empty) {
        print "No changes to stage"
        return
    }

    let input = (($all | str join (char nul)) + (char nul))
    let selected_res = ($input | ^fzf --read0 --print0 --multi --header '📝 Select files to stage (Tab to multi-select)' --preview 'git diff --color=always -- {} 2>/dev/null || bat --color=always -- {} 2>/dev/null || cat -- {}' --preview-window 'right:60%:wrap' | complete)
    let selected = ($selected_res.stdout | split row (char nul) | where {|x| $x | is-not-empty })

    if ($selected | is-not-empty) {
        ^git add -- ...$selected
        let n = ($selected | length)
        print $"Staged ($n) files"
        ^git status --short
    }
}

# ── Destructive operations ──────────────────────────────────────────────────

# Hard-reset the current branch after showing context and confirming.
def grhh [] {
    let branch_res = (^git rev-parse --abbrev-ref HEAD | complete)
    let branch = ($branch_res.stdout | str trim)
    if (($branch_res.exit_code != 0) or ($branch | is-empty)) {
        error make {msg: "Not in a git repository"}
    }
    let commit_res = (^git rev-parse --short HEAD | complete)
    let commit = if (($commit_res.exit_code == 0) and (($commit_res.stdout | str trim) | is-not-empty)) {
        $commit_res.stdout | str trim
    } else {
        "unknown"
    }

    print ""
    print $"  ⚠️  Hard reset: ($branch) at ($commit)"
    print "  This discards staged and unstaged changes to tracked files."
    print "  Untracked files are left alone."
    print ""
    let status_res = (^git status --short --branch | complete)
    if ($status_res.stdout | is-not-empty) { print -n $status_res.stdout }
    if ($status_res.stderr | is-not-empty) { print -e -n $status_res.stderr }

    if not (confirm $"Discard all tracked changes and reset ($branch) to ($commit)?") {
        print "Hard reset cancelled"
        return
    }

    ^git reset --hard HEAD
}

# ── Worktree management ─────────────────────────────────────────────────────

# Create a Git worktree for a branch (parallel development).
def git-wt-add [branch?: any, path?: any] {
    let branch = ($branch | default "" | into string)
    let path_arg = ($path | default "" | into string)
    if ($branch | is-empty) {
        error make {msg: "usage: git-wt-add <branch> [path]"}
    }
    let wt_path = if ($path_arg | is-empty) { $"../($branch)" } else { $path_arg }

    let show = (^git show-ref --verify --quiet $"refs/heads/($branch)" | complete)
    if $show.exit_code == 0 {
        ^git worktree add $wt_path $branch
    } else {
        ^git worktree add -b $branch $wt_path
    }
    print $"Worktree created: ($branch) → ($wt_path)"
}

# Remove a Git worktree interactively.
def git-wt-remove [] {
    if (which fzf | is-empty) {
        ^git worktree list
        return
    }

    let list_res = (^git worktree list | complete)
    if ($list_res.stderr | is-not-empty) { print -e -n $list_res.stderr }
    let lines = ($list_res.stdout | lines | where {|l| not ($l | str contains "(bare)") })
    let input = ($lines | str join (char nl))
    let fzf_res = ($input | ^fzf --header '🌳 Select worktree to remove' | complete)
    let selected = ($fzf_res.stdout | str trim)
    let wt = if ($selected | is-empty) { "" } else { $selected | split row -r '\s+' | first }

    if ($wt | is-not-empty) {
        if (confirm $"Remove worktree: ($wt)?") {
            ^git worktree remove $wt
            print $"Worktree removed: ($wt)"
        }
    }
}

# ── Commit utilities ────────────────────────────────────────────────────────

# Fixup a previous commit interactively (select via FZF).
def git-fixup [] {
    if (which fzf | is-empty) {
        error make {msg: "fzf required for interactive fixup"}
    }

    let log_res = (^git log --oneline -30 | complete)
    if ($log_res.stderr | is-not-empty) { print -e -n $log_res.stderr }
    let fzf_res = ($log_res.stdout | ^fzf --header '🔧 Select commit to fixup' --preview 'git show --color=always {1}' | complete)
    let selected = ($fzf_res.stdout | str trim)
    let commit = if ($selected | is-empty) { "" } else { $selected | split row -r '\s+' | first }

    if ($commit | is-not-empty) {
        ^git commit --fixup $commit
        print $"Fixup commit created for: ($commit)"
        if (confirm "Auto-squash now?") {
            ^git rebase -i --autosquash $"($commit)^"
        }
    }
}

# Show recent activity across all branches.
def git-recent [days?: any] {
    let days_arg = ($days | default "" | into string)
    let days = if ($days_arg | is-empty) { "7" } else { $days_arg }
    print ""
    print $"  📋 Git activity \(last ($days) days\)"
    print ""
    let fmt = "%C(auto)%h %C(blue)%an %C(dim)%ar%C(auto)%d %s"
    let res = (^git log --all --oneline --graph $"--since=($days) days ago" $"--format=($fmt)" | complete)
    if ($res.stdout | is-not-empty) { print -n $res.stdout }
    if ($res.stderr | is-not-empty) { print -e -n $res.stderr }
}

# Show a summary of changes between two refs.
def git-changelog [from?: any, to?: any] {
    let from = ($from | default "" | into string)
    let to_arg = ($to | default "" | into string)
    if ($from | is-empty) {
        error make {msg: "usage: git-changelog <from-ref> [to-ref]"}
    }
    let to = if ($to_arg | is-empty) { "HEAD" } else { $to_arg }

    print ""
    print $"  📝 Changelog: ($from) → ($to)"
    print ""
    let res = (^git log --oneline --no-merges $"($from)..($to)" | complete)
    if ($res.stdout | is-not-empty) {
        let lines = ($res.stdout | lines | each {|l| "  " + $l } | str join (char nl))
        print $lines
    }
    if ($res.stderr | is-not-empty) { print -e -n $res.stderr }
}

# ── Repository analysis ─────────────────────────────────────────────────────

# Show the largest files tracked in Git history.
def git-largest-files [count?: any] {
    let count_arg = ($count | default "" | into string)
    let count = if ($count_arg | is-empty) { 10 } else { $count_arg | into int }
    print ""
    print $"  📊 Largest files in Git history \(top ($count)\)"
    print ""

    let res = (^git rev-list --objects --all | ^git cat-file "--batch-check=%(objecttype) %(objectname) %(objectsize) %(rest)" | ^awk '/^blob/{print $3, $4}' | ^sort -rn | ^head -n $count | complete)
    let listing = ($res.stdout | str trim)
    if ($listing | is-not-empty) {
        if (which numfmt | is-not-empty) {
            let formatted = (($listing | ^numfmt --to=iec --field=1 | complete).stdout | str trim)
            if ($formatted | is-not-empty) { print $formatted }
        } else {
            print $listing
        }
    }
    if ($res.stderr | is-not-empty) { print -e -n $res.stderr }
}

# Show code frequency (additions/deletions per week).
def git-frequency [] {
    let res = (^git log --format=format: --numstat | ^awk '{add+=$1; del+=$2} END {printf "  Added: %d lines\n  Deleted: %d lines\n  Net: %+d lines\n", add, del, add-del}' | complete)
    if ($res.stdout | is-not-empty) { print -n $res.stdout }
    if ($res.stderr | is-not-empty) { print -e -n $res.stderr }
}
