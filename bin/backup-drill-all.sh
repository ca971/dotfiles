#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/backup-drill-all.sh
# @description Run the decrypt/list drill and the temporary-home total-loss
#              recovery drill with the same arguments.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         bin/backup-drill.sh, bin/recovery-drill.sh,
#              scripts/install-backup-drill-schedule.sh
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo="${DOTFILES_DIR:-${HOME:?}/dev/src/github.com/ca971/dotfiles}"

"$repo/bin/backup-drill.sh" "$@"
"$repo/bin/recovery-drill.sh" "$@"
