# @file        home/dot_config/fish/functions/tmuxp-init.fish
# @description Copy the default tmuxp workspace to <project>/.tmuxp.yaml.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function tmuxp-init --description 'Copy the default tmuxp workspace to <project>/.tmuxp.yaml'
    set -l root $argv[1]
    if test -z "$root"
        set root (git rev-parse --show-toplevel 2>/dev/null)
        test -n "$root"; or set root (pwd)
    end
    set -l target "$root/.tmuxp.yaml"
    set -l xdg $XDG_CONFIG_HOME
    test -n "$xdg"; or set xdg "$HOME/.config"
    set -l template "$xdg/tmux/templates/tmuxp-dev.yaml"
    if test -e "$target"
        echo "tmuxp layout already exists: $target" >&2
        return 1
    end
    if not test -f "$template"
        echo "tmuxp template not found: $template" >&2
        return 1
    end
    cp "$template" "$target"; and chmod 644 "$target"
    echo "tmuxp layout created: $target"
end
