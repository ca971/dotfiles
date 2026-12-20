# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/helpers.bash
# @description Shared Bats helpers for temporary homes and isolated fixture
#              setup.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         justfile, tests/apply.bats
# ═══════════════════════════════════════════════════════════════════════════

# IMPORTANT: Tests must never touch the operator's real HOME. This helper
# redirects HOME and every XDG directory to a temporary directory.

setup_dotfiles() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
  local chezmoi_bin
  chezmoi_bin=$(cd "$repo" && mise which chezmoi 2> /dev/null) ||
    chezmoi_bin=$(command -v chezmoi)
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-v3.XXXXXX")
  export HOME="$tmp"
  export XDG_CONFIG_HOME="$tmp/.config"
  export XDG_DATA_HOME="$tmp/.local/share"
  export XDG_CACHE_HOME="$tmp/.cache"
  export XDG_STATE_HOME="$tmp/.local/state"
  unset MISE_CONFIG_DIR
  "$chezmoi_bin" --source "$repo" apply >/dev/null
}

teardown_dotfiles() {
  rm -rf "$tmp"
}
