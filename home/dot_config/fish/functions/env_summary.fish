# @file        home/dot_config/fish/functions/env_summary.fish
# @description Show shell startup environment summary (for debugging).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function env_summary --description 'Show shell startup environment summary (for debugging)'
    printf '\n  🔧 Environment Summary\n'
    printf '  ─────────────────────────────────\n'
    set -l config_dir $__fish_config_dir
    test -n "$config_dir"; or set config_dir "$XDG_CONFIG_HOME/fish"
    printf '  FISH_CFG:  %s\n' "$config_dir"
    printf '  EDITOR:    %s\n' "$EDITOR"
    printf '  PAGER:     %s\n' "$PAGER"
    printf '  SHELL:     %s\n' "$SHELL"
    printf '  TERM:      %s\n' "$TERM"
    printf '  LANG:      %s\n' "$LANG"
    printf '  HOME:      %s\n' "$HOME"
    printf '  USER:      %s\n' "$USER"
    set -l pkg_mgr unknown
    for candidate in brew nix-env pacman apt dnf zypper apk xbps-install pkg pkg_add pkgin
        if type -q $candidate
            set pkg_mgr $candidate
            break
        end
    end
    printf '  PKG_MGR:   %s\n' "$pkg_mgr"
    printf '  ─────────────────────────────────\n\n'
end
