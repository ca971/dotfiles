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

# Fingerprint of the repository state used as the cache key for the applied
# test HOME (HEAD + working tree, so local edits invalidate the cache).
_dotfiles_test_home_key() {
  local digest_cmd
  if command -v sha256sum >/dev/null 2>&1; then
    digest_cmd="sha256sum"
  else
    digest_cmd="shasum -a 256"
  fi
  {
    git -C "$repo" rev-parse HEAD 2>/dev/null || true
    git -C "$repo" status --porcelain 2>/dev/null || true
    git -C "$repo" diff HEAD --binary 2>/dev/null || true
  } | $digest_cmd | awk '{print $1}'
}

setup_dotfiles() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
  local chezmoi_bin key cache_root cache_dir staging tmp_root
  tmp_root="${TMPDIR:-/tmp}"
  tmp_root="${tmp_root%/}"
  tmp=$(mktemp -d "${tmp_root}/dotfiles-v3.XXXXXX")
  export HOME="$tmp"
  export XDG_CONFIG_HOME="$tmp/.config"
  export XDG_DATA_HOME="$tmp/.local/share"
  export XDG_CACHE_HOME="$tmp/.cache"
  export XDG_STATE_HOME="$tmp/.local/state"
  export GNUPGHOME="$tmp/.local/share/gnupg"
  unset GPG_AGENT_INFO
  unset MISE_CONFIG_DIR

  # Hermetic zinit stub: the isolated HOME has no plugin checkout, and the real
  # generated plugins.zsh would otherwise clone it and fetch snippets over the
  # network in every zsh test. Tests that need real zinit behaviour are not part
  # of the unit suite (generator tests inspect the generated text instead).
  mkdir -p "$XDG_DATA_HOME/zinit/zinit.git"
  printf 'zinit() { :; }\n' >"$XDG_DATA_HOME/zinit/zinit.git/zinit.zsh"

  # Applying the repository with chezmoi takes seconds per test (hundreds of
  # files and templates); copying a pre-applied tree takes milliseconds. The
  # cache is private to the current user, keyed by the repository state and
  # rebuilt whenever the checkout changes.
  key=$(_dotfiles_test_home_key)
  cache_root="${tmp_root}/dotfiles-test-home-cache-$(id -u)"
  cache_dir="${cache_root}/${key}"
  if [ -d "${cache_dir}" ] && [ -f "${cache_dir}.ready" ]; then
    cp -R "${cache_dir}/." "$tmp/"
    # Some rendered files embed the absolute HOME path (e.g. mcpservers.json):
    # rewrite the path recorded when the cache was built to the new test HOME.
    local old_home
    old_home=$(cat "${cache_dir}.home" 2>/dev/null || true)
    if [ -n "${old_home}" ] && [ "${old_home}" != "$tmp" ]; then
      grep -rlF -- "${old_home}" "$tmp" 2>/dev/null | while IFS= read -r f; do
        OLD_HOME="${old_home}" NEW_HOME="$tmp" perl -pi -e 's/\Q$ENV{OLD_HOME}\E/$ENV{NEW_HOME}/g' "$f"
      done
    fi
    return 0
  fi

  local lock="${cache_root}/.${key}.lock"
  mkdir -p "$cache_root" 2>/dev/null || true
  if ! mkdir "$lock" 2>/dev/null; then
    # Another bats worker is building the cache: wait for it (up to ~60 s)
    # and reuse its result when it appears.
    local waited=0
    while [ -d "$lock" ] && [ "$waited" -lt 300 ]; do
      sleep 0.2
      waited=$((waited + 1))
    done
    if [ -d "${cache_dir}" ] && [ -f "${cache_dir}.ready" ]; then
      cp -R "${cache_dir}/." "$tmp/"
      old_home=$(cat "${cache_dir}.home" 2>/dev/null || true)
      if [ -n "${old_home}" ] && [ "${old_home}" != "$tmp" ]; then
        grep -rlF -- "${old_home}" "$tmp" 2>/dev/null | while IFS= read -r f; do
          OLD_HOME="${old_home}" NEW_HOME="$tmp" perl -pi -e 's/\Q$ENV{OLD_HOME}\E/$ENV{NEW_HOME}/g' "$f"
        done
      fi
      return 0
    fi
  fi

  chezmoi_bin=$(cd "$repo" && mise which chezmoi 2>/dev/null) ||
    chezmoi_bin=$(command -v chezmoi)
  "$chezmoi_bin" --source "$repo" apply --exclude encrypted,scripts >/dev/null

  if [ -d "$lock" ] && [ -d "$cache_root" ]; then
    staging="${cache_root}/.${key}.$$"
    rm -rf "$staging"
    if cp -R "$tmp" "$staging" 2>/dev/null; then
      rm -rf "$cache_dir"
      if mv "$staging" "$cache_dir" 2>/dev/null; then
        : >"${cache_dir}.ready"
        printf '%s\n' "$tmp" >"${cache_dir}.home"
        find "$cache_root" -mindepth 1 -maxdepth 1 ! -name "$key" ! -name "${key}.ready" \
          ! -name "${key}.home" ! -name "${key}.lock" -exec rm -rf {} + 2>/dev/null || true
      else
        rm -rf "$staging"
      fi
    else
      rm -rf "$staging"
    fi
    rmdir "$lock" 2>/dev/null || true
  fi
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
