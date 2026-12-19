#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/profile-helper.sh
# @description Resolve the effective profile/features from the generated
#              mise profile snapshot, which is the runtime source of truth.
# @author      ca971
# @license     MIT
# @since       2026-12-19
# @see         scripts/generate.py, home/dot_config/mise/conf.d/10-profile.toml
# ═══════════════════════════════════════════════════════════════════════════

# shellcheck shell=bash

_dotfiles_profile_file() {
  if [[ -n "${DOTFILES_PROFILE_FILE:-}" ]]; then
    printf '%s\n' "$DOTFILES_PROFILE_FILE"
  else
    printf '%s\n' "${repo_dir:?repo_dir is required}/home/dot_config/mise/conf.d/10-profile.toml"
  fi
}

# @description Print the generated active host profile.
dotfiles_active_profile() {
  local file profile
  file="$(_dotfiles_profile_file)"
  profile="$(sed -n 's/^# Active profile: //p' "$file")"
  [[ -n "$profile" ]] || return 1
  printf '%s\n' "${profile%%$'\n'*}"
}

# @description Print the generated effective feature list.
dotfiles_active_features() {
  local file features
  file="$(_dotfiles_profile_file)"
  features="$(sed -n 's/^# Active features: //p' "$file")"
  [[ -n "$features" ]] || return 1
  printf '%s\n' "${features%%$'\n'*}"
}
