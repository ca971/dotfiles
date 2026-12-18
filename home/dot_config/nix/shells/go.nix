# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nix/shells/go.nix
# @description Nix development shell for Go projects.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/nix/flake.nix
# ═══════════════════════════════════════════════════════════════════════════

{ pkgs }:

pkgs.mkShell {
  name = "go-dev";

  buildInputs = with pkgs; [
    go
    gopls
    gotools
    golangci-lint
    delve
    go-task
  ];

  env = {
    GOPATH = "$HOME/.local/share/go";
    GOBIN = "$HOME/.local/share/go/bin";
  };

  shellHook = ''
    echo "  🔵 Go dev shell"
    echo "  $(go version)"
    export PATH="$GOBIN:$PATH"
  '';
}
