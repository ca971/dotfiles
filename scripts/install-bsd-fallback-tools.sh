#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-bsd-fallback-tools.sh
# @description Build the few tools that some BSD package repositories do not
#              ship (NetBSD: chezmoi/just; optional gitleaks) into
#              ~/.local/bin using the Go and Rust toolchains. No-op when the
#              commands already exist.
# @author      ca971
# @license     MIT
# @since       2026-12-31
# @see         bootstrap.sh, manifests/sources/netbsd-packages.txt
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

bin_dir="$HOME/.local/bin"
mkdir -p "$bin_dir"
export PATH="$bin_dir:$PATH"

need() {
  command -v "$1" >/dev/null 2>&1
}

# pkgsrc installs Go/Rust under /usr/pkg/go*/bin or /usr/pkg/bin; make the
# toolchain discoverable before giving up.
for candidate in /usr/pkg/go/bin /usr/pkg/go*/bin /usr/local/go/bin \
  /usr/pkg/rust/bin /usr/pkg/cargo/bin /usr/local/bin /usr/pkg/bin; do
  if [ -d "$candidate" ]; then
    case ":$PATH:" in
      *":$candidate:"*) ;;
      *) PATH="$candidate:$PATH" ;;
    esac
  fi
done
export PATH

if ! need chezmoi; then
  if ! need go; then
    if command -v go127 >/dev/null 2>&1; then
      go() { go127 "$@"; }
    fi
  fi
  if ! need go; then
    printf 'bsd-tools: chezmoi is missing and Go is unavailable; install go (pkg/pkgin) or restore chezmoi manually\n' >&2
    exit 1
  fi
  printf 'bsd-tools: building chezmoi v2.75.1 from source with Go\n'
  src_dir="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-chezmoi.XXXXXX")"
  git clone --depth 1 --branch v2.75.1 https://github.com/twpayne/chezmoi.git "$src_dir" >/dev/null 2>&1
  (cd "$src_dir" && go build -o "$bin_dir/chezmoi" .)
  rm -rf "$src_dir"
fi

if ! need just; then
  if ! need cargo; then
    printf 'bsd-tools: just is missing and Cargo is unavailable; install rust (pkg/pkgin) or install just manually\n' >&2
    exit 1
  fi
  printf 'bsd-tools: building just 1.48.1 with Cargo\n'
  CARGO_INSTALL_ROOT="$HOME/.local" cargo install --locked just --version 1.48.1
fi

for tool in chezmoi just; do
  need "$tool" || {
    printf 'bsd-tools: %s is still unavailable after fallback installation\n' "$tool" >&2
    exit 1
  }
done

printf 'bsd-tools: ready (%s, %s)\n' "$(chezmoi --version | head -1)" "$(just --version)"
