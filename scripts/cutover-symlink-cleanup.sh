#!/usr/bin/env bash
# shellcheck shell=bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/cutover-symlink-cleanup.sh
# @description Retire legacy v1 symlinks from the home directory while
#              preserving current and archived targets.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         docs/MIGRATION.md
# ═══════════════════════════════════════════════════════════════════════════

# ═══════════════════════════════════════════════════════════════════════════
# MODULE DEFINITION
# ═══════════════════════════════════════════════════════════════════════════
#
# WARNING: The default mode is a dry run; pass --apply to unlink paths.
#
# IMPORTANT: --apply refuses to run unless the canonical dotfiles checkout is v3.

set -euo pipefail

apply=0
case "${1:-}" in
  "")
    ;;
  --apply)
    apply=1
    ;;
  -h | --help)
    printf 'Usage: %s [--apply]\n' "$0"
    printf 'Default is a dry run; --apply requires a v3 checkout at ~/dev/src/github.com/ca971/dotfiles.\n'
    exit 0
    ;;
  *)
    printf 'Usage: %s [--apply]\n' "$0" >&2
    exit 2
    ;;
esac

repo="${HOME:?}/dev/src/github.com/ca971/dotfiles"
if ((apply)); then
  if [[ ! -f "$repo/.chezmoiroot" ]] || [[ "$(<"$repo/.chezmoiroot")" != "home" ]] || [[ ! -f "$repo/bootstrap.sh" ]]; then
    printf 'Refusing to apply: %s does not look like the v3 checkout.\n' "$repo" >&2
    exit 1
  fi
fi

# ═══════════════════════════════════════════════════════════════════════════
# LEGACY PATH LIST
# ═══════════════════════════════════════════════════════════════════════════

paths=(
  "$HOME/.bash_profile"
  "$HOME/.bashrc"
  "$HOME/.zshenv"
  "$HOME/.gitconfig"
  "$HOME/.git-templates"
  "$HOME/.gitattributes_global"
  "$HOME/.gitignore_global"
  "$HOME/.gitmessage"
  "$HOME/.hushlogin"
  "$HOME/.default-gems"
  "$HOME/.gemrc"
  "$HOME/.bundle"
  "$HOME/.config/fish/config.fish"
  "$HOME/.config/nushell/config.nu"
  "$HOME/.config/nushell/env.nu"
  "$HOME/.config/tmux"
  "$HOME/.config/mise"
  "$HOME/.config/tpm"
  "$HOME/.config/topgrade.toml"
  "$HOME/.config/topgrade.d"
  "$HOME/.config/colima"
  "$HOME/.config/atuin"
  "$HOME/.config/yt-dlp"
  "$HOME/.config/nix/flake.nix"
  "$HOME/.config/nix/nix.conf"
  "$HOME/.local/share/gnupg/gpg.conf"
  "$HOME/.local/share/gnupg/gpg-agent.conf"
  "$HOME/.ssh/config.d/00-defaults.conf"
  "$HOME/.ssh/config.d/10-github.conf"
  "$HOME/.ssh/config.d/15-colima.conf"
  "$HOME/.ssh/config.d/15-orbstack.conf"
  "$HOME/.ssh/config.d/20-work.conf"
  "$HOME/.ssh/config.d/30-personal.conf"
  "$HOME/.ssh/config.d/90-fallback.conf"
)

# ═══════════════════════════════════════════════════════════════════════════
# LINK CLASSIFICATION
# ═══════════════════════════════════════════════════════════════════════════

is_old_link() {
  case "$1" in
    "$HOME/dotfiles/"* | "$HOME/.dotfiles/"* | "$HOME/dotfiles-v3/"*)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

# ═══════════════════════════════════════════════════════════════════════════
# EXECUTION
# ═══════════════════════════════════════════════════════════════════════════

changed=0
kept=0
for path in "${paths[@]}"; do
  if [[ -L "$path" ]]; then
    target="$(readlink "$path")"
    if is_old_link "$target"; then
      if ((apply)); then
        unlink "$path"
        printf 'unlinked  %s\n' "$path"
      else
        printf 'would unlink  %s -> %s\n' "$path" "$target"
      fi
      changed=$((changed + 1))
    else
      printf 'kept (target is not an old dotfiles tree)  %s -> %s\n' "$path" "$target"
      kept=$((kept + 1))
    fi
  elif [[ -e "$path" ]]; then
    printf 'kept (not a symlink)  %s\n' "$path"
    kept=$((kept + 1))
  fi
done

# ═══════════════════════════════════════════════════════════════════════════
# REPORTING
# ═══════════════════════════════════════════════════════════════════════════

if [[ -e "$HOME/.zprofile" && ! -L "$HOME/.zprofile" ]]; then
  printf 'note: ~/.zprofile is a regular file; back up and merge it manually.\n' >&2
fi

if ((apply)); then
  printf 'Done: %d link(s) removed, %d path(s) kept.\n' "$changed" "$kept"
else
  printf 'Dry run: %d link(s) would be removed, %d path(s) kept.\n' "$changed" "$kept"
fi
