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
  chezmoi_bin=$(cd "$repo" && mise which chezmoi 2>/dev/null) ||
    chezmoi_bin=$(command -v chezmoi)
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-v3.XXXXXX")
  export HOME="$tmp"
  export XDG_CONFIG_HOME="$tmp/.config"
  export XDG_DATA_HOME="$tmp/.local/share"
  export XDG_CACHE_HOME="$tmp/.cache"
  export XDG_STATE_HOME="$tmp/.local/state"
  export GNUPGHOME="$tmp/.local/share/gnupg"
  unset GPG_AGENT_INFO
  unset MISE_CONFIG_DIR
  "$chezmoi_bin" --source "$repo" apply --exclude encrypted,scripts >/dev/null
}

teardown_dotfiles() {
  gpgconf --kill all >/dev/null 2>&1 || true
  if [ -n "${TEST_AGENT_PID:-}" ]; then
    kill "$TEST_AGENT_PID" 2>/dev/null || true
    unset TEST_AGENT_PID
  fi
  if [ -n "${TEST_AGENT_DIR:-}" ]; then
    rm -rf "$TEST_AGENT_DIR"
    unset TEST_AGENT_DIR
  fi
  rm -rf "$tmp"
}

# Start a disposable ssh-agent for tests that exercise signing-load/doctor.
# teardown_dotfiles() kills it even when an assertion fails.
start_test_ssh_agent() {
  local agent_env
  TEST_AGENT_DIR=$(mktemp -d /tmp/dotfiles-ssh-agent.XXXXXX) || return 1
  agent_env=$(ssh-agent -s -a "$TEST_AGENT_DIR/socket" 2>/dev/null) ||
    {
      rm -rf "$TEST_AGENT_DIR"
      unset TEST_AGENT_DIR
      return 1
    }
  eval "$agent_env" >/dev/null
  export TEST_AGENT_PID="$SSH_AGENT_PID"
  export TEST_AGENT_DIR
}
