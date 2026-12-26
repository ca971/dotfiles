# @file        home/dot_config/fish/functions/tmuxp-save.fish
# @description Save the current tmux session layout to the project's .tmuxp.yaml.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function tmuxp-save --description "Save the current tmux session layout to the project's .tmuxp.yaml"
    set -l root $argv[1]
    if test -z "$root"
        set root (git rev-parse --show-toplevel 2>/dev/null)
        test -n "$root"; or set root (pwd)
    end
    set -l target "$root/.tmuxp.yaml"
    if not type -q tmuxp
        echo 'tmuxp not installed (run: uv tool install tmuxp)' >&2
        return 1
    end
    set -l session (command tmux display-message -p '#{session_name}' 2>/dev/null)
    if test -z "$session"
        echo 'tmuxp-save must be run inside tmux' >&2
        return 1
    end
    set -l socket (command tmux display-message -p '#{socket_path}' 2>/dev/null)
    set -l backup ''
    if test -f "$target"
        set backup "$target.bak"
        if not cp "$target" "$backup"
            echo "cannot back up $target" >&2
            return 1
        end
    end
    set -l args -q -y --force -o "$target"
    if test -n "$socket"
        set -a args -S "$socket"
    end
    if not tmuxp freeze $args $session
        if test -n "$backup"
            mv "$backup" "$target"
        else
            rm -f "$target"
        end
        echo 'tmuxp freeze failed; layout not saved' >&2
        return 1
    end
    chmod 644 "$target"
    echo "tmuxp layout saved: $target"
end
