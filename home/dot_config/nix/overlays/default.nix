# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nix/overlays/default.nix
# @description Internal overlay layered onto the flake inputs for its devShells.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/nix/flake.nix
# ═══════════════════════════════════════════════════════════════════════════

# Custom package overlays
final: prev: {
  # Example: pin a specific version
  # my-custom-tool = prev.my-tool.overrideAttrs (old: {
  #   version = "1.2.3";
  #   src = prev.fetchFromGitHub { ... };
  # });
}
