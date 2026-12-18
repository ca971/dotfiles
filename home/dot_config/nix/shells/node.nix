# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nix/shells/node.nix
# @description Nix development shell for Node.js and TypeScript projects.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/nix/flake.nix
# ═══════════════════════════════════════════════════════════════════════════

{ pkgs }:

pkgs.mkShell {
  name = "node-dev";

  buildInputs = with pkgs; [
    nodejs_22
    nodePackages.typescript
    nodePackages.typescript-language-server
    nodePackages.eslint
    nodePackages.prettier
    nodePackages.pnpm
  ];

  env = {
    NODE_ENV = "development";
  };

  shellHook = ''
    echo "  🟢 Node.js dev shell"
    echo "  $(node --version)"
    echo "  $(npm --version)"
  '';
}
