# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nix/templates/go/flake.nix
# @description Nix flake template for a Go development environment.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/nix/flake.nix
# ═══════════════════════════════════════════════════════════════════════════

{
  description = "Go project";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { nixpkgs, flake-utils, ... }:
    flake-utils.lib.eachDefaultSystem (system:
      let pkgs = import nixpkgs { inherit system; };
      in {
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [ go_1_23 gopls golangci-lint ];
          shellHook = "echo '🔵 Go ready — $(go version)'";
        };
      }
    );
}
