#!/usr/bin/env bash
# First-install entry point for a new macOS or Linux machine.

set -euo pipefail

REPO_URL="${DOTFILES_REPO:-https://github.com/ca971/dotfiles.git}"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"
BRANCH="${DOTFILES_BRANCH:-main}"
OS="$(uname -s)"

log() {
  printf '==> %s\n' "$*"
}

fail() {
  printf 'install: %s\n' "$*" >&2
  exit 1
}

case "$OS" in
  Darwin | Linux) ;;
  *) fail "unsupported operating system: $OS" ;;
esac

if [[ "$OS" == "Darwin" ]] && ! xcode-select -p >/dev/null 2>&1; then
  log "Installing Xcode Command Line Tools"
  xcode-select --install >/dev/null 2>&1 || true
  fail "finish the Xcode Command Line Tools installation, then rerun install.sh"
fi

if [[ "$OS" == "Darwin" ]] && ! command -v brew >/dev/null 2>&1; then
  log "Installing Homebrew"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
fi

if [[ "$OS" == "Darwin" ]] && ! command -v brew >/dev/null 2>&1; then
  fail "Homebrew is still unavailable after installation"
fi

if ! command -v git >/dev/null 2>&1; then
  if [[ "$OS" == "Darwin" ]]; then
    log "Installing git"
    brew install git
  else
    fail "git is required; install it and rerun install.sh"
  fi
fi

if ! command -v mise >/dev/null 2>&1; then
  if [[ "$OS" == "Darwin" ]]; then
    log "Installing mise"
    brew install mise
  else
    log "Installing mise"
    curl -fsSL https://mise.run | sh
    export PATH="$HOME/.local/bin:$PATH"
  fi
fi

if [[ -e "$DOTFILES_DIR" ]]; then
  if [[ -n "$(ls -A "$DOTFILES_DIR" 2>/dev/null)" ]]; then
    fail "$DOTFILES_DIR already exists; move it away or set DOTFILES_DIR"
  fi
else
  mkdir -p "$(dirname "$DOTFILES_DIR")"
fi

if [[ ! -d "$DOTFILES_DIR/.git" ]]; then
  log "Cloning dotfiles into $DOTFILES_DIR"
  git clone --branch "$BRANCH" "$REPO_URL" "$DOTFILES_DIR"
fi

cd "$DOTFILES_DIR"
exec sh "$DOTFILES_DIR/bootstrap.sh"
