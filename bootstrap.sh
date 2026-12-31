#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        bootstrap.sh
# @description Provision a macOS, Linux or BSD workstation from a fresh clone:
#              install prerequisites, apply the chezmoi source, install
#              packages, Linux Flatpak apps and pCloud Desktop, install Nix
#              for the workstation profile, configure the mise, uv and bun
#              toolchains, and install Hermes Agent when the ai feature is active.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         install.sh, docs/ARCHITECTURE.md
# ═══════════════════════════════════════════════════════════════════════════

# ═══════════════════════════════════════════════════════════════════════════
# MODULE DEFINITION
# ═══════════════════════════════════════════════════════════════════════════
#
# IMPORTANT: This script writes into the current HOME and may install system
# packages with administrator privileges. Run it only from a trusted checkout.
#
# NOTE: `bootstrap.sh --fast` skips the prerequisite installer and all package
# phases (system packages, Flatpak, pCloud, Nix, uv, bun, Hermes) for an already
# provisioned host while still running the mise toolchain and chezmoi apply.
# `--full` (the default) forces the package phases. Set
# DOTFILES_SKIP_PACKAGES=1 to skip the system-package, Flatpak,
# pCloud, Nix, uv, bun and Hermes phases while still applying the repository and
# the global mise toolchain. Set DOTFILES_SKIP_NIX=1,
# DOTFILES_SKIP_NIX_TRUST=1, DOTFILES_SKIP_PCLOUD=1,
# DOTFILES_SKIP_FLATPAK=1 or DOTFILES_SKIP_HERMES=1 to skip those steps
# independently.

set -eu

is_bsd() {
  case "$(uname -s)" in
    FreeBSD | OpenBSD | NetBSD) return 0 ;;
    *) return 1 ;;
  esac
}

if is_bsd; then
  # BSD: the toolchain comes from pkg (manifests/*-packages.txt); mise has no
  # BSD assets. Never let mise auto-install or rewrite the shared lockfile.
  export MISE_AUTO_INSTALL=0
  export MISE_EXEC_AUTO_INSTALL=0
  export MISE_LOCKFILE=0
  export MISE_LOCKED=0
fi

# Optional flags:
#   --fast  skip the prerequisite installer and the package phases (system
#           packages, Flatpak, pCloud, Nix, uv, bun, Hermes) for an already
#           provisioned host; the mise toolchain and chezmoi apply still run.
#   --full  the default: run every package phase (use for deliberate updates).
# Other arguments are passed through to `chezmoi apply`.
fast_mode=0
while [ $# -gt 0 ]; do
  case "$1" in
    --fast)
      fast_mode=1; shift
      ;;
    --full)
      fast_mode=0; shift
      ;;
    --)
      shift; break
      ;;
    *) break ;;
  esac
done

repo_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)

# ═══════════════════════════════════════════════════════════════════════════
# PREREQUISITES
# ═══════════════════════════════════════════════════════════════════════════
#
# NOTE: install.sh sets DOTFILES_PREREQUISITES_DONE=1 after running the shared
# installer so the same package setup is not repeated here.

if [ "$fast_mode" = 1 ]; then
  export DOTFILES_PREREQUISITES_DONE=1
  export DOTFILES_SKIP_PACKAGES=1
  printf '%s\n' 'bootstrap: --fast: skipping prerequisites and package phases'
fi

if [ "${DOTFILES_PREREQUISITES_DONE:-0}" != "1" ]; then
  bash "$repo_dir/scripts/install-prerequisites.sh"
fi

# ═══════════════════════════════════════════════════════════════════════════
# TOOLCHAIN ENVIRONMENT
# ═══════════════════════════════════════════════════════════════════════════

# Known install locations for tools created by the prerequisite installer.
export PATH="$HOME/.local/bin:$PATH"
if [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [ -x /usr/local/bin/brew ]; then
  eval "$(/usr/local/bin/brew shellenv)"
elif [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

packages_installed=0
if is_bsd && [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ]; then
  # BSD uses the native pkg/pkg_add/pkgin manifests for the whole toolchain.
  # Install them before apply so chezmoi, python and just exist on a fresh VM.
  bash "$repo_dir/scripts/install-system-packages.sh"
  bash "$repo_dir/scripts/install-bsd-fallback-tools.sh"
  packages_installed=1
fi

if ! is_bsd && ! command -v mise >/dev/null 2>&1; then
  printf '%s\n' 'bootstrap: mise is required; see https://mise.jdx.dev/getting-started.html' >&2
  exit 1
fi

# ═══════════════════════════════════════════════════════════════════════════
# REPOSITORY TOOLCHAIN
# ═══════════════════════════════════════════════════════════════════════════

cd "$repo_dir"
if ! is_bsd; then
  mise trust "$repo_dir/.mise.toml" >/dev/null 2>&1 || true
  mise install
fi

# Seed chezmoi's config before the first apply: age-encrypted files cannot be
# decrypted until the config knows the identity and recipient. On a fresh
# machine the age identity itself is restored manually from Proton Pass first.
if [ ! -f "$HOME/.config/chezmoi/chezmoi.toml" ] &&
  [ -f "$repo_dir/home/dot_config/chezmoi/private_chezmoi.toml" ]; then
  install -d -m 700 "$HOME/.config/chezmoi"
  install -m 600 "$repo_dir/home/dot_config/chezmoi/private_chezmoi.toml" \
    "$HOME/.config/chezmoi/chezmoi.toml"
fi

# DOTFILES_BOOTSTRAP=1 tells the run_onchange_install-packages script that this
# bootstrap runs the package installers itself (no double work).
if is_bsd; then
  if [ -f "$HOME/.config/age/dotfiles-yubikey.txt" ]; then
    DOTFILES_BOOTSTRAP=1 chezmoi --source "$repo_dir" apply "$@"
  else
    printf '%s\n' \
      'bootstrap: age identity missing; applying non-encrypted files only.' \
      'bootstrap: restore ~/.config/age/dotfiles-yubikey.txt then run just apply.' >&2
    DOTFILES_BOOTSTRAP=1 chezmoi --source "$repo_dir" apply --exclude encrypted "$@"
  fi
else
  if [ -f "$HOME/.config/age/dotfiles-yubikey.txt" ]; then
    DOTFILES_BOOTSTRAP=1 mise exec -- chezmoi --source "$repo_dir" apply "$@"
  else
    printf '%s\n' \
      'bootstrap: age identity missing; applying non-encrypted files only.' \
      'bootstrap: restore ~/.config/age/dotfiles-yubikey.txt then run just apply.' >&2
    DOTFILES_BOOTSTRAP=1 mise exec -- chezmoi --source "$repo_dir" apply --exclude encrypted "$@"
  fi
fi

# Materialise the machine-local override SSOT (idempotent, never overwrites).
sh "$repo_dir/scripts/init-local-overrides.sh" ||
  printf 'bootstrap: local overrides init skipped\n' >&2

# apply may have installed the global ~/.config/mise configuration; install
# the workstation toolchain declared there as well (not on BSD).
if ! is_bsd; then
  mise trust "$HOME/.config/mise/config.toml" >/dev/null 2>&1 || true
fi

# ═══════════════════════════════════════════════════════════════════════════
# SYSTEM PACKAGES
# ═══════════════════════════════════════════════════════════════════════════
#
# WARNING: On Linux this phase can invoke sudo and modify system packages.

# Install system packages before the global mise toolchain; on Linux these
# include the build dependencies needed by Python/Ruby and similar runtimes.
if [ "$packages_installed" = "0" ] && [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ]; then
  bash "$repo_dir/scripts/install-system-packages.sh"
fi

# ═══════════════════════════════════════════════════════════════════════════
# FLATPAK APPLICATIONS (LINUX WORKSTATION)
# ═══════════════════════════════════════════════════════════════════════════
#
# The Linux GUI application layer. Flatpak apps are installed per-user from
# Flathub; minimal/server have no Flatpak entries, and macOS skips this phase.

if [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ] && [ "${DOTFILES_SKIP_FLATPAK:-0}" != "1" ]; then
  bash "$repo_dir/scripts/install-flatpak-apps.sh"
fi

# ═══════════════════════════════════════════════════════════════════════════
# PCLOUD DESKTOP (MACOS)
# ═══════════════════════════════════════════════════════════════════════════
#
# pCloud has no maintained official Homebrew cask. Its signed upstream package
# is installed with a pinned version and SHA-256 on macOS.

if [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ] && [ "${DOTFILES_SKIP_PCLOUD:-0}" != "1" ]; then
  bash "$repo_dir/scripts/install-pcloud-desktop.sh"
fi

# ═══════════════════════════════════════════════════════════════════════════
# NIX (WORKSTATION PROFILE)
# ═══════════════════════════════════════════════════════════════════════════
#
# Nix is a development-shell host, not a package manager for the
# workstation. The installer script itself checks the active profile and
# exits without changes unless it is `workstation`. On macOS the trust helper then
# records the invoking user in /etc/nix/nix.custom.conf.

if [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ] && [ "${DOTFILES_SKIP_NIX:-0}" != "1" ]; then
  bash "$repo_dir/scripts/install-nix.sh"
  bash "$repo_dir/scripts/install-nix-trust.sh"
fi

# ═══════════════════════════════════════════════════════════════════════════
# GLOBAL MISE TOOLCHAIN
# ═══════════════════════════════════════════════════════════════════════════
#
# IMPORTANT: The checked-in lockfile is authoritative; --locked keeps installs
# reproducible and prevents platform-specific lockfile rewrites.
#
# Perl is part of the toolchain and is required by Erlang's kerl/OTP build.
# Install it first and expose its architecture-specific bin directory to
# configure. `mise where perl` returns the install root, not the executable
# directory; the latter is under perl-<platform>/bin.
if is_bsd; then
  : # pkg provides the BSD toolchain
else
  mise install --locked perl
  for _perl_bin in $(mise bin-paths perl); do
    PATH="$_perl_bin:$PATH"
  done
  export PATH
  unset _perl_bin
  mise install --locked
fi

# ═══════════════════════════════════════════════════════════════════════════
# UV TOOLS
# ═══════════════════════════════════════════════════════════════════════════

if ! is_bsd && [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ]; then
  mise exec -- bash "$repo_dir/scripts/install-uv-tools.sh"
fi

# ═══════════════════════════════════════════════════════════════════════════
# BUN GLOBAL TOOLS
# ═══════════════════════════════════════════════════════════════════════════
#
# Restore the global npm-compatible CLI tools from manifests/bun with the
# tracked bun.lock. The `bun` runtime itself comes from the global mise
# configuration; hosts without bun skip the phase.

if ! is_bsd && [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ] && command -v bun >/dev/null 2>&1; then
  bash "$repo_dir/scripts/install-bun-tools.sh"
fi

# ═══════════════════════════════════════════════════════════════════════════
# FISH PLUGINS (FISHER)
# ═══════════════════════════════════════════════════════════════════════════
#
# fisher (the fish plugin manager) and the plugins listed in
# shells/fish/fisher-plugins.txt. No-op where fish is not installed.

if [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ] && command -v fish >/dev/null 2>&1; then
  bash "$repo_dir/scripts/install-fish-plugins.sh" ||
    printf '%s\n' 'bootstrap: fish plugins failed (network?) — re-run scripts/install-fish-plugins.sh' >&2
fi

# ═══════════════════════════════════════════════════════════════════════════
# HERMES AGENT (AI FEATURE)
# ═══════════════════════════════════════════════════════════════════════════
#
# Hermes Agent is not a mise package; its upstream installer owns the Python
# checkout and product build. The installer script itself checks the active
# features and exits without changes unless the `ai` feature is active.

if ! is_bsd && [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ] && [ "${DOTFILES_SKIP_HERMES:-0}" != "1" ]; then
  bash "$repo_dir/scripts/install-hermes-agent.sh"
fi

# ═══════════════════════════════════════════════════════════════════════════
# SSHD HARDENING (ALL PLATFORMS)
# ═══════════════════════════════════════════════════════════════════════════
#
# Installs the hardened sshd drop-in (macOS, Linux, FreeBSD) or a delimited
# block in sshd_config (OpenBSD, NetBSD), validates with sshd -t and enables
# the service. No-op where sshd is not installed (containers).
if [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ] && [ "${DOTFILES_SKIP_SSHD:-0}" != "1" ]; then
  bash "$repo_dir/scripts/sshd-hardening.sh" --enable || true
fi
