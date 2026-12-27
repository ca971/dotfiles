# @file        home/dot_config/fish/functions/fish-update-check.fish
# @description Dry-run summary of what fish-update would do.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function fish-update-check --description 'Show what would be updated (dry run)'
    printf '\n  🔍 Update Check\n'
    printf '  ─────────────────────────────────\n'

    printf '  Config:    '
    if set -l out (git -C $DOTFILES_DIR fetch --dry-run 2>&1)
        if test -n "$out"
            printf 'updates available\n'
        else
            printf 'up to date ✅\n'
        end
    else
        printf 'check failed ❌\n'
    end

    printf '  Plugins:   '
    if type -q fisher
        printf 'check with fisher list / fisher update\n'
    else
        printf 'fisher not installed\n'
    end

    if type -q mise
        printf '  Mise:      '
        set -l outdated (mise outdated 2>/dev/null | wc -l | string trim)
        if test $outdated -gt 0
            printf '%d tools outdated\n' $outdated
        else
            printf 'up to date ✅\n'
        end
    end
    printf '  ─────────────────────────────────\n\n'
end
