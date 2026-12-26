# @file        home/dot_config/fish/functions/tmuxp-edit.fish
# @description Edit the current project's tmuxp layout.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function tmuxp-edit --description "Edit the current project's tmuxp layout"
    set -l root $argv[1]
    if test -z "$root"
        set root (git rev-parse --show-toplevel 2>/dev/null)
        test -n "$root"; or set root (pwd)
    end
    set -l target "$root/.tmuxp.yaml"
    if not test -f "$target"
        echo "no project layout at $target (run: tmuxp-init)" >&2
        return 1
    end
    set -l editor $EDITOR
    test -n "$editor"; or set editor nvim
    $editor "$target"
end
