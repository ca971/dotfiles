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
set -q DOTFILES_DIR; or set -gx DOTFILES_DIR "$HOME/dev/src/github.com/ca971/dotfiles"

# ── SHELL ────────────────────────────────────────────────────────────────────
# $SHELL is the login shell (zsh). Tools such as tmux use it to pick the shell
# for new panes: while inside fish, point it at fish so tmux opens fish too.
if test "$SHELL" != (status fish-path)
    set -gx SHELL (status fish-path)
end

# ── Shared env (generated natively from definitions/env.toml) ───────────────
test -r "$DOTFILES_DIR/shells/fish/generated/env.fish"
and source "$DOTFILES_DIR/shells/fish/generated/env.fish"

# ── Local overrides (native, no shell bridge) ────────────────────────────────
# local/local.env carries machine-local `export NAME=VALUE` lines. They are
# parsed natively (a Bash subprocess on every startup was a needless runtime
# dependency); the generated environment above stays canonical: only the names
# present in local.env are overridden. Quotes are stripped; no expansion.
function __dotfiles_import_local_env
    set -l file "$DOTFILES_DIR/local/local.env"
    test (count $argv) -ge 1; and set file $argv[1]
    test -r "$file"; or return
    for line in (cat -- "$file")
        set -l match (string match -r '^\s*export\s+([A-Za-z_][A-Za-z0-9_]*)=(.*)$' -- "$line")
        test (count $match) -ge 3; or continue
        set -l name $match[2]
        set -l value $match[3]
        if string match -q -- '"*"' "$value"
            set value (string sub -s 2 -e -1 -- "$value")
        else if string match -q -- "'*'" "$value"
            set value (string sub -s 2 -e -1 -- "$value")
        end
        switch "$name"
            case PATH PWD OLDPWD SHLVL _ BASH_VERSION BASH_VERSINFO BASH_SOURCE BASH_ENV SHELLOPTS BASHOPTS EUID UID PPID
                continue
        end
        set -gx $name $value
    end
end
# ── dotfiles env vault (dot-secrets) ─────────────────────────────────────────
if test -x "$HOME/.local/bin/dot-secrets"
    "$HOME/.local/bin/dot-secrets" export --shell fish 2>/dev/null | source
end

__dotfiles_import_local_env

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
        if test "$dir" != /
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
        if test "$dir" != /
            set dir (string replace -r '/+$' '' -- "$dir")
        end
        if not contains -- "$dir" $new_path
            set -a new_path "$dir"
        end
    end
    set -gx PATH $new_path
end

__dotfiles_path_rebuild

# ── Starship theme (shared resolver) ─────────────────────────────────────────
function __dotfiles_resolve_starship_theme
    set -l __dotfiles_starship_theme (sh "$DOTFILES_DIR/themes/starship-selector.sh" --print-theme 2>/dev/null)
    set -l __dotfiles_starship_config (sh "$DOTFILES_DIR/themes/starship-selector.sh" --print-config 2>/dev/null)
    if test -n "$__dotfiles_starship_theme"
        set -gx STARSHIP_THEME $__dotfiles_starship_theme
    end
    if test -n "$__dotfiles_starship_config"
        set -gx STARSHIP_CONFIG $__dotfiles_starship_config
    end
end

# ── Portable abbreviations generated from definitions/aliases.toml ──────────
test -f "$DOTFILES_DIR/shells/fish/generated/aliases.fish"; and source "$DOTFILES_DIR/shells/fish/generated/aliases.fish"

# The cross-platform `ports` helper (lsof/ss/netstat) supersedes the Linux-only
# `ss -tulpn` abbreviation from definitions/aliases.toml.
abbr --erase ports 2>/dev/null

# NOTE: fzf key bindings come from the fzf.fish plugin (fisher), not from
# `fzf --fish` — the two integrations conflict.
# ── Tool init cache ──────────────────────────────────────────────────────────
# Cache the combined init output and rebuild only when a resolved tool path
# changes. This avoids seven external commands on every interactive startup.
set -l __dotfiles_tool_cache "$XDG_CACHE_HOME/dotfiles/fish"
mkdir -p "$__dotfiles_tool_cache"
set -l __dotfiles_tool_init "$__dotfiles_tool_cache/tool-inits.fish"
set -l __dotfiles_tool_stamp_file "$__dotfiles_tool_cache/tool-inits.stamp"
set -l __dotfiles_tool_paths
for __dotfiles_tool in starship zoxide atuin direnv fzf carapace navi
    set -l __dotfiles_tool_path (command -v $__dotfiles_tool)
    set -a __dotfiles_tool_paths "$__dotfiles_tool=$__dotfiles_tool_path"
end
set -l __dotfiles_tool_stamp "dotfiles-fish-tool-init-v2|"(string join '|' -- $__dotfiles_tool_paths)
set -l __dotfiles_cached_stamp
if test -r "$__dotfiles_tool_stamp_file"
    set __dotfiles_cached_stamp (cat -- "$__dotfiles_tool_stamp_file" 2>/dev/null)
end
# The stamp only carries the mise shim path (unchanged by a mise upgrade); the
# cached init embeds the resolved versioned path. Compare mtimes like zsh.
set -l __dotfiles_tool_stale 0
for __dotfiles_tool_entry in $__dotfiles_tool_paths
    set -l __dotfiles_tool_file (string split -m 1 '=' -- $__dotfiles_tool_entry)[2]
    if test -n "$__dotfiles_tool_file"; and test "$__dotfiles_tool_file" -nt "$__dotfiles_tool_init"
        set __dotfiles_tool_stale 1
    end
end
if test "$__dotfiles_tool_stamp" != "$__dotfiles_cached_stamp"; or test $__dotfiles_tool_stale -eq 1; or not test -r "$__dotfiles_tool_init"
    begin
        type -q starship; and starship init fish --print-full-init
        type -q zoxide; and zoxide init fish --cmd cd
        type -q atuin; and atuin init fish --disable-up-arrow
        type -q direnv; and direnv hook fish
        type -q carapace; and carapace _carapace fish
        type -q navi; and navi widget fish 2>/dev/null
    end >"$__dotfiles_tool_init"
    printf '%s\n' "$__dotfiles_tool_stamp" >"$__dotfiles_tool_stamp_file"
end
source "$__dotfiles_tool_init"

# carapace emits "complete -e <cmd>" for every command it registers, which wipes
# the dotfiles completions fish would otherwise autoload. Restore ours after it.
for __dotfiles_completion in dot dot-secrets httpstatus mssh pathshow tmuxp-edit tmuxp-init tmuxp-save tssh
    set -l __dotfiles_completion_file "$__fish_config_dir/completions/$__dotfiles_completion.fish"
    if test -r "$__dotfiles_completion_file"
        complete -e -c $__dotfiles_completion
        source "$__dotfiles_completion_file"
    end
end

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
set -g __dotfiles_starship_palettes catppuccin_mocha catppuccin_macchiato catppuccin_frappe catppuccin_latte tokyonight gruvbox_material nord rose_pine kanagawa everforest solarized_osaka nvim_statusline
set -g __dotfiles_starship_separators slant powerline round

function dot
    switch "$argv[1]"
        case theme th
            if test (count $argv) -ge 2
                switch $argv[2]
                    case powerline nerd
                        if test (count $argv) -ge 3; and not contains -- $argv[3] $__dotfiles_starship_palettes
                            echo "  ✗ Unknown palette: $argv[3]"
                            return 1
                        end
                        if test (count $argv) -ge 4; and not contains -- $argv[4] $__dotfiles_starship_separators
                            echo "  ✗ Unknown separator: $argv[4]"
                            return 1
                        end
                        set -gx DOTFILES_STARSHIP_THEME $argv[2]
                        sh "$DOTFILES_DIR/themes/starship-selector.sh" --set-theme $argv[2] >/dev/null 2>&1
                        if test (count $argv) -ge 3
                            set -gx DOTFILES_STARSHIP_PALETTE $argv[3]
                            sh "$DOTFILES_DIR/themes/starship-selector.sh" --set-palette $argv[3] >/dev/null 2>&1
                        end
                        if test (count $argv) -ge 4
                            set -gx DOTFILES_STARSHIP_SEPARATOR $argv[4]
                            sh "$DOTFILES_DIR/themes/starship-selector.sh" --set-separator $argv[4] >/dev/null 2>&1
                        end
                        __dotfiles_resolve_starship_theme
                        echo "  ✓ Theme: $argv[2]"
                    case minimal
                        set -gx DOTFILES_STARSHIP_THEME $argv[2]
                        sh "$DOTFILES_DIR/themes/starship-selector.sh" --set-theme $argv[2] >/dev/null 2>&1
                        __dotfiles_resolve_starship_theme
                        echo "  ✓ Theme: $argv[2]"
                    case palette pal
                        if test (count $argv) -ge 3
                            if contains -- $argv[3] $__dotfiles_starship_palettes
                                set -gx DOTFILES_STARSHIP_PALETTE $argv[3]
                                sh "$DOTFILES_DIR/themes/starship-selector.sh" --set-palette $argv[3] >/dev/null 2>&1
                                __dotfiles_resolve_starship_theme
                                echo "  ✓ Palette: $argv[3]"
                            else
                                echo "  ✗ Unknown palette: $argv[3]"
                                echo "  Available: "(string join ' ' $__dotfiles_starship_palettes)
                            end
                        else
                            set -l __current (sh "$DOTFILES_DIR/themes/starship-selector.sh" --print-palette 2>/dev/null)
                            test -n "$__current"; or set __current catppuccin_mocha
                            echo "  palette: $__current"
                            echo "  available: "(string join ' ' $__dotfiles_starship_palettes)
                        end
                    case separator sep
                        if test (count $argv) -ge 3
                            if contains -- $argv[3] $__dotfiles_starship_separators
                                set -gx DOTFILES_STARSHIP_SEPARATOR $argv[3]
                                sh "$DOTFILES_DIR/themes/starship-selector.sh" --set-separator $argv[3] >/dev/null 2>&1
                                __dotfiles_resolve_starship_theme
                                echo "  ✓ Separator: $argv[3]"
                            else
                                echo "  ✗ Unknown separator: $argv[3]"
                                echo "  Available: "(string join ' ' $__dotfiles_starship_separators)
                            end
                        else
                            set -l __current (sh "$DOTFILES_DIR/themes/starship-selector.sh" --print-separator 2>/dev/null)
                            test -n "$__current"; or set __current slant
                            echo "  separator: $__current"
                            echo "  available: "(string join ' ' $__dotfiles_starship_separators)
                        end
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

# ── dot-secrets wrapper: reload the vault into this shell after unlock ────────
function dot-secrets
    DOTFILES_SECRETS_AUTOEXPORT=1 command dot-secrets $argv
    set -l rc $status
    if test $rc -eq 0; and test (count $argv) -ge 1; and contains -- $argv[1] unlock edit
        command dot-secrets export --shell fish 2>/dev/null | source
        echo 'dot-secrets: loaded into this shell' >&2
    end
    return $rc
end

# ── Fish-specific ────────────────────────────────────────────────────────────
set -g fish_greeting ""

# Optional vi key bindings: set DOTFILES_FISH_VI=1 in the environment.
if set -q DOTFILES_FISH_VI
    fish_vi_key_bindings
end

# ── Bitcoin toolkit (vault-gated, shared with zsh) ───────────────────────────
test -r "$DOTFILES_DIR/shells/fish/bitcoin.fish"; and source "$DOTFILES_DIR/shells/fish/bitcoin.fish"

# ── Local ────────────────────────────────────────────────────────────────────
__dotfiles_path_rebuild
test -f "$DOTFILES_DIR/local/local.fish"; and source "$DOTFILES_DIR/local/local.fish"
__dotfiles_resolve_starship_theme
__dotfiles_path_clean

alias show_path pathshow
