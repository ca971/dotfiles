# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/helpers-update.nu
# @description Nushell port of the fish-update family: dotfiles config pull,
#              SSOT regeneration, tool upgrades, system upgrade and a dry-run
#              check.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         home/dot_config/fish/functions/fish-update*.fish
# ═══════════════════════════════════════════════════════════════════════════

# ── nu-update ────────────────────────────────────────────────────────────────

# Update dotfiles config, SSOT, tools and system packages.
# Scopes: all (default), config, ssot, plugins, tools, system.
def nu-update [scope?: string] {
    let scope = ($scope | default "all" | str trim)
    let valid = ["all" "config" "ssot" "plugins" "tools" "system"]
    if not ($scope in $valid) {
        error make {msg: $"nu-update: unknown scope '($scope)' — expected one of: ($valid | str join ', ')"}
    }

    let started = (date now)
    print ""
    print $"  🔄 Nushell Update — scope: ($scope)"
    print "  ═══════════════════════════════════"
    print ""

    # Nushell has no plugin manager (fish's `fisher` has no equivalent).
    if $scope in ["all" "plugins"] {
        print "  Plugins:   not applicable — Nushell has no plugin manager"
    }

    # Build the step list up front. Optional tools are only added when they
    # are installed, mirroring fish-update's `type -q` guards.
    mut steps = []
    if $scope in ["all" "config"] {
        if (which git | is-not-empty) {
            $steps = ($steps | append {
                name: "Pull dotfiles from Git"
                run: {|| ^git -C $env.DOTFILES_DIR pull --rebase --autostash }
            })
        } else {
            print "  ⚠ git is not installed — skipping dotfiles pull"
        }
    }
    if $scope in ["all" "ssot"] {
        if (which just | is-not-empty) {
            $steps = ($steps | append {
                name: "Regenerate SSOT files"
                run: {|| ^just --working-directory $env.DOTFILES_DIR generate }
            })
        } else {
            print "  ⚠ just is not installed — skipping SSOT regeneration"
        }
    }
    if $scope in ["all" "tools"] {
        if (which mise | is-not-empty) {
            $steps = ($steps | append {
                name: "Upgrade mise tools"
                run: {|| ^mise upgrade --yes }
            })
        }
        if (which atuin | is-not-empty) {
            $steps = ($steps | append {
                name: "Sync Atuin history"
                run: {|| ^atuin sync }
            })
        }
        if (which tldr | is-not-empty) {
            $steps = ($steps | append {
                name: "Update TLDR cache"
                run: {|| ^tldr --update }
            })
        }
    }
    if $scope in ["all" "system"] {
        if (which topgrade | is-not-empty) {
            $steps = ($steps | append {
                name: "System upgrade (topgrade)"
                run: {|| ^topgrade --yes --cleanup }
            })
        }
    }

    # Run each step, capture its output and report pass/fail.
    let results = ($steps | enumerate | each {|item|
        let step = $item.item
        print -n $"  [($item.index + 1)] ($step.name)..."
        let res = (do $step.run | complete)
        if $res.exit_code == 0 {
            print " ✅"
        } else {
            print " ❌"
        }
        {
            name: $step.name
            ok: ($res.exit_code == 0)
            stdout: $res.stdout
            stderr: $res.stderr
        }
    })

    let total = ($results | length)
    let ok_count = ($results | where {|r| $r.ok } | length)
    let failed = ($results | where {|r| not $r.ok })
    let fail_count = ($failed | length)
    let elapsed = ((((date now) - $started) / 1sec) | math floor | into int)

    if $fail_count > 0 {
        print ""
        for r in $failed {
            print $"  ❌ ($r.name)"
            let detail = (
                [($r.stdout | str trim) ($r.stderr | str trim)]
                | where {|line| $line | is-not-empty }
                | str join (char newline)
            )
            if ($detail | is-not-empty) {
                print $detail
            }
        }
    }

    print ""
    print "  ═══════════════════════════════════"
    print $"  Total:   ($total) steps"
    print $"  Success: ($ok_count) ✅"
    if $fail_count > 0 {
        print $"  Failed:  ($fail_count) ❌"
    }
    print $"  Time:    ($elapsed)s"
    print "  ═══════════════════════════════════"
    print ""

    if $fail_count > 0 {
        error make {msg: "Some update steps failed — check output above"}
    }
    print "  All updates completed successfully"
}

# Update only the dotfiles config (git pull).
def nu-update-config [] { nu-update config }

# Regenerate only the SSOT files (just generate).
def nu-update-ssot [] { nu-update ssot }

# Run only the plugins scope (not applicable: Nushell has no plugin manager).
def nu-update-plugins [] { nu-update plugins }

# Run only the system upgrade (topgrade).
def nu-update-system [] { nu-update system }

# ── nu-update-check ──────────────────────────────────────────────────────────

# Show what nu-update would do without changing anything (dry run).
def nu-update-check [] {
    print ""
    print "  🔍 Update Check"
    print "  ─────────────────────────────────"

    print -n "  Config:    "
    if (which git | is-empty) {
        print "git not installed"
    } else {
        let res = (^git -C $env.DOTFILES_DIR fetch --dry-run | complete)
        let output = (([$res.stdout $res.stderr] | str join "") | str trim)
        if $res.exit_code != 0 {
            print "check failed ❌"
        } else if ($output | is-not-empty) {
            print "updates available"
        } else {
            print "up to date ✅"
        }
    }

    print "  Plugins:   not applicable — Nushell has no plugin manager"

    print -n "  Mise:      "
    if (which mise | is-empty) {
        print "not installed"
    } else {
        let res = (^mise outdated | complete)
        if $res.exit_code != 0 {
            print "check failed ❌"
        } else {
            let outdated = ($res.stdout | lines | where {|line| ($line | str trim) | is-not-empty } | length)
            if $outdated > 0 {
                print $"($outdated) tools outdated"
            } else {
                print "up to date ✅"
            }
        }
    }

    print "  ─────────────────────────────────"
    print ""
}
