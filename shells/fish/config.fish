# ═══════════════════════════════════════════════════════════════════════════
# @file        shells/fish/config.fish
# @description Fish interactive shell configuration that delegates to the
#              shared Fish tree.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         shells/shared/env.sh
# ═══════════════════════════════════════════════════════════════════════════

if not status is-interactive
    return
end

# ── Dotfiles ─────────────────────────────────────────────────────────────────
set -q DOTFILES_DIR; or set -gx DOTFILES_DIR "$HOME/dotfiles"

# ── Shared env (generated once from definitions/env.toml) ───────────────────
# Reuse the Bash-compatible generated fragment so POSIX parameter expansion
# and conditional exports behave exactly as they do in zsh/Bash.
function __dotfiles_import_env
    if not type -q bash
        return
    end
    bash --noprofile --norc -c '
        source "$1" || exit 1
        if [ -r "$2" ]; then source "$2" || exit 1; fi
        while IFS= read -r __name; do
            printf "%s\0%s\0" "$__name" "${!__name-}"
        done < <(compgen -e)
    ' _ "$DOTFILES_DIR/shells/shared/env.generated.sh" "$DOTFILES_DIR/local/local.env" |
        while read -lz __name; and read -lz __value
            if not string match -rq '^[A-Za-z_][A-Za-z0-9_]*$' -- "$__name"
                continue
            end
            switch "$__name"
                case PATH PWD OLDPWD SHLVL _ BASH_VERSION BASH_VERSINFO BASH_SOURCE BASH_ENV SHELLOPTS BASHOPTS EUID UID PPID
                    continue
            end
            set -gx $__name $__value
        end
end
__dotfiles_import_env

# ── Fish-specific XDG ────────────────────────────────────────────────────────
set -q XDG_CONFIG_HOME; or set -gx XDG_CONFIG_HOME "$HOME/.config"
set -q XDG_DATA_HOME; or set -gx XDG_DATA_HOME "$HOME/.local/share"
set -q XDG_CACHE_HOME; or set -gx XDG_CACHE_HOME "$HOME/.cache"
set -q XDG_STATE_HOME; or set -gx XDG_STATE_HOME "$HOME/.local/state"
set -q DEV_HOME; or set -gx DEV_HOME "$HOME/dev"
set -q MISE_CONFIG_DIR; or set -gx MISE_CONFIG_DIR "$XDG_CONFIG_HOME/mise"
set -q MISE_DATA_DIR; or set -gx MISE_DATA_DIR "$XDG_DATA_HOME/mise"
set -q MISE_CACHE_DIR; or set -gx MISE_CACHE_DIR "$XDG_CACHE_HOME/mise"
set -q ATUIN_CONFIG_DIR; or set -gx ATUIN_CONFIG_DIR "$XDG_CONFIG_HOME/atuin"
set -q DOCKER_CONFIG; or set -gx DOCKER_CONFIG "$XDG_CONFIG_HOME/docker"
set -q RIPGREP_CONFIG_PATH; or set -gx RIPGREP_CONFIG_PATH "$XDG_CONFIG_HOME/ripgrep/config"

# ── Homebrew environment ─────────────────────────────────────────────────────
if test -x /opt/homebrew/bin/brew
    eval (/opt/homebrew/bin/brew shellenv)
else if test -x /usr/local/bin/brew
    eval (/usr/local/bin/brew shellenv)
else if test -x /home/linuxbrew/.linuxbrew/bin/brew
    eval (/home/linuxbrew/.linuxbrew/bin/brew shellenv)
end

# ── PATH rebuild (ordered, deduplicated, missing entries removed) ───────────
function __dotfiles_path_clean
    set -l new_path
    for dir in $PATH
        if test -z "$dir"; or not string match -q '/*' -- "$dir"; or not test -d "$dir"
            continue
        end
        if test "$dir" != "/"
            set dir (string replace -r '/+$' '' -- "$dir")
        end
        if not contains -- "$dir" $new_path
            set -a new_path "$dir"
        end
    end
    set -gx PATH $new_path
end

function __dotfiles_path_rebuild
    set -l brew "$HOMEBREW_PREFIX"
    if test -z "$brew"
        if test -d /opt/homebrew
            set brew /opt/homebrew
        else if test -d /home/linuxbrew/.linuxbrew
            set brew /home/linuxbrew/.linuxbrew
        else if test -d /usr/local/Homebrew
            set brew /usr/local
        end
    end
    set -g __dotfiles_brew_prefix "$brew"
    set -l candidates
    if test -r "$DOTFILES_DIR/shells/fish/generated/path-candidates.fish"
        source "$DOTFILES_DIR/shells/fish/generated/path-candidates.fish"
        set candidates $__dotfiles_path_candidates
    end

    set -l new_path
    for dir in $candidates $PATH
        if test -z "$dir"; or not string match -q '/*' -- "$dir"; or not test -d "$dir"
            continue
        end
        if test "$dir" != "/"
            set dir (string replace -r '/+$' '' -- "$dir")
        end
        if not contains -- "$dir" $new_path
            set -a new_path "$dir"
        end
    end
    set -gx PATH $new_path
end

__dotfiles_path_rebuild

# ── Starship theme ───────────────────────────────────────────────────────────
if set -q SSH_CONNECTION; or set -q SSH_CLIENT
    set -gx STARSHIP_CONFIG "$DOTFILES_DIR/themes/starship-minimal.toml"
else if test -d /etc/pve
    set -gx STARSHIP_CONFIG "$DOTFILES_DIR/themes/starship-nerd.toml"
else
    set -gx STARSHIP_CONFIG "$DOTFILES_DIR/themes/starship-powerline.toml"
end
set -gx STARSHIP_CACHE "$XDG_CACHE_HOME/starship"

# ── Frozen v1 compatibility aliases ──────────────────────────────────────────
test -f "$DOTFILES_DIR/compat/aliases.fish"; and source "$DOTFILES_DIR/compat/aliases.fish"

# ── Tool inits (Fish-native — can't use shared dispatcher) ──────────────────
type -q starship; and starship init fish | source
type -q zoxide; and zoxide init fish --cmd cd | source
type -q atuin; and atuin init fish --disable-up-arrow | source
type -q direnv; and direnv hook fish | source
type -q fzf; and fzf --fish 2>/dev/null | source
type -q carapace; and carapace _carapace fish | source
type -q navi; and navi widget fish 2>/dev/null | source

# ── Yazi cd-on-exit (Fish-specific syntax) ───────────────────────────────────
if type -q yazi
    function y
        set tmp (mktemp -t "yazi-cwd.XXXXXX")
        yazi $argv --cwd-file="$tmp"
        set cwd (cat -- "$tmp" 2>/dev/null)
        if test -n "$cwd" -a "$cwd" != "$PWD"
            cd -- "$cwd"
        end
        rm -f -- "$tmp"
    end
end

# ── dot wrapper (Fish-specific syntax) ───────────────────────────────────────
function dot
    switch "$argv[1]"
        case theme th
            if test (count $argv) -ge 2
                switch $argv[2]
                    case powerline minimal nerd
                        set -gx STARSHIP_CONFIG "$DOTFILES_DIR/themes/starship-$argv[2].toml"
                        set -gx STARSHIP_THEME $argv[2]
                        echo "  ✓ Theme: $argv[2]"
                    case '*'
                        command dot theme $argv[2..]
                end
            else
                command dot theme
            end
        case cd
            cd "$DOTFILES_DIR"
        case '*'
            command dot $argv
    end
end

# ── Fish-specific ────────────────────────────────────────────────────────────
set -g fish_greeting ""

# ── Local ────────────────────────────────────────────────────────────────────
__dotfiles_path_rebuild
test -f "$DOTFILES_DIR/local/local.fish"; and source "$DOTFILES_DIR/local/local.fish"
__dotfiles_path_clean

alias show_path pathshow
