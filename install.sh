#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        install.sh
# @description First-install entry point: install OS prerequisites, clone
#              the repository, and hand off to bootstrap.sh.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         bootstrap.sh, README.md
# ═══════════════════════════════════════════════════════════════════════════

# ═══════════════════════════════════════════════════════════════════════════
# MODULE DEFINITION
# ═══════════════════════════════════════════════════════════════════════════
#
# WARNING: When invoked through curl, install.sh itself is not authenticated;
# read it before running. The remote prerequisite script is verified against a
# pinned SHA-256.
#
# NOTE: The destination must be empty or nonexistent; existing data is never
# overwritten.

set -euo pipefail

REPO_URL="${DOTFILES_REPO:-https://github.com/ca971/dotfiles.git}"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dev/src/github.com/ca971/dotfiles}"
BRANCH="${DOTFILES_BRANCH:-main}"
RAW_BASE="${DOTFILES_RAW_BASE:-https://raw.githubusercontent.com/ca971/dotfiles/${BRANCH}}"
OS="$(uname -s)"
PREREQ_SHA256="c520328d8350d5341838a927c4a0d30f0c67005ad41d3712c1381721dcbc2657"

log() {
  printf '==> %s\n' "$*"
}

fail() {
  printf 'install: %s\n' "$*" >&2
  exit 1
}

# ═══════════════════════════════════════════════════════════════════════════
# VERIFICATION
# ═══════════════════════════════════════════════════════════════════════════

sha256_file() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  elif command -v openssl >/dev/null 2>&1; then
    openssl dgst -sha256 "$1" | awk '{print $NF}'
  else
    fail 'no SHA-256 utility available to verify the prerequisite installer.'
  fi
}

case "$OS" in
  Darwin | Linux | FreeBSD | OpenBSD | NetBSD) ;;
  *) fail "unsupported operating system: $OS" ;;
esac

# ═══════════════════════════════════════════════════════════════════════════
# PREREQUISITES
# ═══════════════════════════════════════════════════════════════════════════

prereq_script=""
script_path="${BASH_SOURCE[0]:-}"
if [[ -n "$script_path" && -f "$script_path" ]]; then
  script_dir=$(CDPATH='' cd -- "$(dirname -- "$script_path")" && pwd)
  if [[ -f "$script_dir/scripts/install-prerequisites.sh" ]]; then
    prereq_script="$script_dir/scripts/install-prerequisites.sh"
  fi
fi

temporary_prereq_script=""
if [[ -z "$prereq_script" ]]; then
  if ! command -v curl >/dev/null 2>&1; then
    fail 'curl is required to fetch the prerequisite installer.'
  fi
  temporary_prereq_script=$(mktemp "${TMPDIR:-/tmp}/dotfiles-prereq.XXXXXX")
  trap 'rm -f "$temporary_prereq_script"' EXIT
  log "Fetching prerequisite installer from $RAW_BASE"
  # A private repository needs an authenticated raw fetch: CI exports
  # GH_TOKEN/GITHUB_TOKEN, locally `gh auth token` provides one.
  raw_token="${GH_TOKEN-}"
  if [[ -z "$raw_token" ]]; then raw_token="${GITHUB_TOKEN-}"; fi
  if [[ -z "$raw_token" ]] && command -v gh >/dev/null 2>&1; then
    raw_token="$(gh auth token 2>/dev/null || true)"
  fi
  if [[ -n "$raw_token" ]]; then
    curl -fsSL -H "Authorization: Bearer $raw_token" "$RAW_BASE/scripts/install-prerequisites.sh" -o "$temporary_prereq_script" ||
      fail "unable to fetch $RAW_BASE/scripts/install-prerequisites.sh"
  else
    curl -fsSL "$RAW_BASE/scripts/install-prerequisites.sh" -o "$temporary_prereq_script" ||
      fail "unable to fetch $RAW_BASE/scripts/install-prerequisites.sh"
  fi
  expected_prereq_sha="${DOTFILES_PREREQ_SHA256:-$PREREQ_SHA256}"
  actual_prereq_sha=$(sha256_file "$temporary_prereq_script")
  if [[ "$actual_prereq_sha" != "$expected_prereq_sha" ]]; then
    fail "prerequisite installer checksum mismatch: expected $expected_prereq_sha, got $actual_prereq_sha"
  fi
  prereq_script="$temporary_prereq_script"
fi

log "Installing OS prerequisites"
bash "$prereq_script" </dev/null
if [[ -n "$temporary_prereq_script" ]]; then
  rm -f -- "$temporary_prereq_script"
  temporary_prereq_script=""
  trap - EXIT
fi

# ═══════════════════════════════════════════════════════════════════════════
# TOOLCHAIN ENVIRONMENT
# ═══════════════════════════════════════════════════════════════════════════

# Make tools installed by the prerequisite script visible to this shell.
export PATH="$HOME/.local/bin:$PATH"
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

if ! command -v git >/dev/null 2>&1; then
  fail 'git is still unavailable after installing prerequisites.'
fi

# ═══════════════════════════════════════════════════════════════════════════
# REPOSITORY CHECKOUT
# ═══════════════════════════════════════════════════════════════════════════

if [[ -e "$DOTFILES_DIR" ]]; then
  if [[ -n "$(ls -A "$DOTFILES_DIR" 2>/dev/null)" ]]; then
    fail "$DOTFILES_DIR already exists; move it away or set DOTFILES_DIR"
  fi
else
  mkdir -p "$(dirname "$DOTFILES_DIR")"
fi

if [[ ! -d "$DOTFILES_DIR/.git" ]]; then
  log "Cloning dotfiles into $DOTFILES_DIR"
  # A private repository needs an authenticated HTTPS clone. The basic auth
  # header goes through git's environment config, never in argv.
  if [[ -n "${raw_token:-}" ]]; then
    _clone_auth=$(printf 'x-access-token:%s' "$raw_token" | base64 | tr -d '\n')
    GIT_CONFIG_COUNT=1 \
      GIT_CONFIG_KEY_0="http.https://github.com/.extraheader" \
      GIT_CONFIG_VALUE_0="AUTHORIZATION: basic $_clone_auth" \
      git clone --branch "$BRANCH" "$REPO_URL" "$DOTFILES_DIR"
    unset _clone_auth
  else
    git clone --branch "$BRANCH" "$REPO_URL" "$DOTFILES_DIR"
  fi
fi

# ═══════════════════════════════════════════════════════════════════════════
# HANDOFF
# ═══════════════════════════════════════════════════════════════════════════

cd "$DOTFILES_DIR"
export DOTFILES_PREREQUISITES_DONE=1
exec sh "$DOTFILES_DIR/bootstrap.sh"
