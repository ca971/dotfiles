# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nix/templates/rust/flake.nix
# @description Nix flake template for a Rust development environment.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/nix/flake.nix
# ═══════════════════════════════════════════════════════════════════════════

{
  description = "Rust project";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    rust-overlay.url = "github:oxalica/rust-overlay";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { nixpkgs, rust-overlay, flake-utils, ... }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ rust-overlay.overlays.default ];
        };
        rust = pkgs.rust-bin.stable.latest.default.override {
          extensions = [ "rust-src" "rust-analyzer" ];
        };
      in
      {
        devShells.default = pkgs.mkShell {
          buildInputs = [ rust pkgs.pkg-config pkgs.openssl.dev ];
          shellHook = "echo '🦀 Rust ready — $(rustc --version)'";
        };
      }
    );
}
