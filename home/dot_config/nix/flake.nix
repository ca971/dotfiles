# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nix/flake.nix
# @description Optional cross-platform Nix flake limited to development
#              shells. It is not invoked by the bootstrap; mise and platform
#              managers own workstation packages.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/nix/nix.conf, home/dot_config/nix/shells/
# ═══════════════════════════════════════════════════════════════════════════

{
  description = "Dotfiles — optional Nix development shells";

  inputs = {
    # ── Core ─────────────────────────────────────────────────────────
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # ── Flake utilities ──────────────────────────────────────────────
    flake-utils.url = "github:numtide/flake-utils";

    # ── Rust toolchain ───────────────────────────────────────────────
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ nixpkgs, flake-utils, rust-overlay, ... }:
    let
      # ── Supported systems ──────────────────────────────────────────
      supportedSystems = [
        "aarch64-darwin"
        "x86_64-darwin"
        "x86_64-linux"
        "aarch64-linux"
      ];

      # ── Per-system outputs ─────────────────────────────────────────
      perSystemOutputs = flake-utils.lib.eachSystem supportedSystems (system:
        let
          # Overlays for customized packages
          overlays = [
            rust-overlay.overlays.default
            (import ./overlays/default.nix)
          ];

          pkgs = import nixpkgs {
            inherit system overlays;
            config.allowUnfree = true;
          };

          # Package sets
          commonPkgs = import ./packages/common.nix { inherit pkgs; };
          devtoolsPkgs = import ./packages/devtools.nix { inherit pkgs; };
          platformPkgs =
            if pkgs.stdenv.isDarwin
            then import ./packages/darwin.nix { inherit pkgs; }
            else import ./packages/linux.nix { inherit pkgs; };

        in
        {
          # ── Dev Shells ─────────────────────────────────────────────
          devShells = {
            # Default — all tools
            default = pkgs.mkShell {
              name = "dotfiles-dev";
              buildInputs = commonPkgs ++ platformPkgs ++ devtoolsPkgs;
              shellHook = ''
                if [ -n "$IN_NIX_SHELL" ]; then
                  echo ""
                  echo "  ⚠️  Already inside a Nix shell ($name)"
                  echo "  Exit first with: exit"
                  echo ""
                else
                  echo ""
                  echo "  ❄️  Nix dev shell — ${system}"
                  echo "  Packages: ${toString (builtins.length (commonPkgs ++ platformPkgs ++ devtoolsPkgs))} tools"
                  echo ""
                fi
              '';
            };

            # Rust
            rust = import ./shells/rust.nix { inherit pkgs; };

            # Python
            python = import ./shells/python.nix { inherit pkgs; };

            # Node.js
            node = import ./shells/node.nix { inherit pkgs; };

            # Go
            go = import ./shells/go.nix { inherit pkgs; };

            # DevOps (K8s, Terraform, Docker, etc.)
            devops = import ./shells/devops.nix { inherit pkgs; };

            # Minimal — just essential CLI tools
            minimal = pkgs.mkShell {
              name = "minimal";
              buildInputs = commonPkgs;
            };
          };

        }
      );

    in
    perSystemOutputs;
}
