# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nix/shells/rust.nix
# @description Nix development shell for Rust projects.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/nix/flake.nix
# ═══════════════════════════════════════════════════════════════════════════

{ pkgs }:

pkgs.mkShell {
  name = "rust-dev";

  buildInputs = with pkgs; [
    rustc
    cargo
    clippy
    rustfmt
    rust-analyzer
    pkg-config
    openssl.dev
    libiconv
    cargo-watch
    cargo-edit
    cargo-nextest
  ];

  shellHook = ''
    echo "  🦀 Rust dev shell"
    echo "  $(rustc --version)"
  '';
}
