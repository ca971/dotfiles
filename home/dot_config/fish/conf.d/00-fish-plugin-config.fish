# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/fish/conf.d/00-fish-plugin-config.fish
# @description Plugin configuration that must be set before the fisher conf.d
#              files load (fish reads conf.d in alphabetical order).
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         shells/fish/fisher-plugins.txt
# ═══════════════════════════════════════════════════════════════════════════

# forgit defines abbreviations named ga, gd, gco, gcb, gsw and gwt by default —
# the dotfiles already own those names (definitions/aliases.toml). Rename the
# conflicting ones; the rest (glo, gso, gss, gsp, gbd, gclean, grb, gbl, …)
# keep their defaults. forgit reads these variables when its plugin loads.
set -gx forgit_add fga
set -gx forgit_diff fgd
set -gx forgit_checkout_commit fgco
set -gx forgit_checkout_branch fgcb
set -gx forgit_switch_branch fgsw
set -gx forgit_worktree fgwt
