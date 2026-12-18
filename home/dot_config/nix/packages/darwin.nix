# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nix/packages/darwin.nix
# @description macOS-specific Nix packages for the workstation.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/nix/flake.nix
# ═══════════════════════════════════════════════════════════════════════════

{ pkgs }:

with pkgs; [
  coreutils
  findutils
  gnugrep
  gnused
  gawk
  gnutar
  pinentry_mac
]
