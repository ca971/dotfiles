# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nix/packages/common.nix
# @description Cross-platform Nix packages shared by the development shells.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/nix/flake.nix
# ═══════════════════════════════════════════════════════════════════════════

{ pkgs }:

with pkgs; [
  # ── Shell & Prompt ─────────────────────────────────────────────────
  zsh
  bash
  fish
  nushell
  starship

  # ── Core CLI ───────────────────────────────────────────────────────
  eza
  bat
  fd
  ripgrep
  fzf
  zoxide
  delta
  sd
  dust
  duf
  tokei
  hyperfine

  # ── Editor ─────────────────────────────────────────────────────────
  neovim

  # ── Git ────────────────────────────────────────────────────────────
  git
  git-lfs
  lazygit
  gh
  difftastic

  # ── Data & HTTP ────────────────────────────────────────────────────
  jq
  yq-go
  xh
  curlie

  # ── Security ───────────────────────────────────────────────────────
  gnupg
  age
  sops
  openssh

  # ── Runtime ────────────────────────────────────────────────────────
  mise

  # ── Monitoring ─────────────────────────────────────────────────────
  btop
  fastfetch
  viddy

  # ── Files ──────────────────────────────────────────────────────────
  yazi
  glow
  lnav

  # ── Shell Tools ────────────────────────────────────────────────────
  tldr
  navi
  direnv
  just
  topgrade
  gum
  carapace

  # ── Multiplexers ───────────────────────────────────────────────────
  tmux
  zellij

  # ── Utilities ──────────────────────────────────────────────────────
  shellcheck
  shfmt
  tree
  wget
  curl
  rsync
  most
]
