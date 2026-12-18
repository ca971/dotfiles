# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nix/packages/linux.nix
# @description Linux-specific Nix packages for the workstation.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/nix/flake.nix
# ═══════════════════════════════════════════════════════════════════════════

{ pkgs }:

with pkgs; [
  iproute2
  procps
  util-linux
  xclip
  wl-clipboard
  libnotify
]
