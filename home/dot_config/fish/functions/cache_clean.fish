# @file        home/dot_config/fish/functions/cache_clean.fish
# @description Clean common cache directories to free disk space.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function cache_clean --description 'Clean common cache directories to free disk space'
    printf '\n  🧹 Cache Cleanup\n\n'

    set -l xdg_cache $XDG_CACHE_HOME
    test -n "$xdg_cache"; or set xdg_cache "$HOME/.cache"
    set -l zsh_cache $ZSH_CACHE_DIR
    test -n "$zsh_cache"; or set zsh_cache "$xdg_cache/zsh"
    set -l cargo_home $CARGO_HOME
    test -n "$cargo_home"; or set cargo_home "$HOME/.cargo"
    set -l go_modcache $GOMODCACHE
    test -n "$go_modcache"; or set go_modcache "$xdg_cache/go/mod"
    set -l mise_cache $MISE_CACHE_DIR
    test -n "$mise_cache"; or set mise_cache "$xdg_cache/mise"

    set -l names ZSH pip npm cargo go mise
    set -l paths "$zsh_cache" "$xdg_cache/pip" "$xdg_cache/npm" "$cargo_home/registry" "$go_modcache" "$mise_cache"

    for i in (seq (count $names))
        set -l name $names[$i]
        set -l path $paths[$i]
        if test -d "$path"
            set -l size (command du -sh "$path" 2>/dev/null | command awk '{print $1}')
            printf '  %-12s %8s  %s\n' "$name" "$size" "$path"
        end
    end

    read -l -P "\nClean these caches? [y/N] " answer
    if string match -qi y -- "$answer"
        for i in (seq (count $names))
            set -l name $names[$i]
            set -l path $paths[$i]
            if test -n "$path"; and test -d "$path"
                command rm -rf "$path"/* 2>/dev/null
                printf '  ✅ Cleaned: %s\n' "$name"
            end
        end
    end
    printf '\n'
end
