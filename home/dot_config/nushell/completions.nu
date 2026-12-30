# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/completions.nu
# @description Nushell completion for the v3 dot CLI; wraps the carapace
#              external completer set by the tool init.
# @author      ca971
# @license     MIT
# @since       2026-12-29
# @see         home/dot_config/zsh/completions/_dot,
#              home/dot_config/fish/completions/dot.fish,
#              shells/bash/completions/dot.bash
# ═══════════════════════════════════════════════════════════════════════════

const __dotfiles_dot_commands = [help h version v status st info i doctor doc dr check plan apply generate gen g update up theme th local lo edit e path cheatsheet cd]
const __dotfiles_dot_theme_actions = [powerline minimal nerd list ls l preview p palette pal separator sep]
const __dotfiles_dot_palettes = [catppuccin_mocha catppuccin_macchiato catppuccin_frappe catppuccin_latte tokyonight gruvbox_material nord rose_pine kanagawa everforest solarized_osaka nvim_statusline]
const __dotfiles_dot_separators = [slant powerline round]
const __dotfiles_dot_local_actions = [status st list ls path init validate check doctor edit e backup restore]

def __dotfiles_dot_matches [candidates: list<string>, prefix: string] {
    $candidates
    | where {|candidate| $candidate | str starts-with $prefix }
    | each {|candidate| {value: $candidate, display: $candidate} }
}

def __dotfiles_dot_complete [spans: list<string>] {
    let words = ($spans | skip 1)
    let count = ($words | length)
    if $count == 0 { return [] }

    let prefix = ($words | last)
    if $count == 1 {
        return (__dotfiles_dot_matches $__dotfiles_dot_commands $prefix)
    }

    let action = ($words | first)
    if ($action == "theme" or $action == "th") {
        if $count == 2 {
            return (__dotfiles_dot_matches $__dotfiles_dot_theme_actions $prefix)
        }
        if $count == 3 {
            if ($words.1 == "powerline" or $words.1 == "nerd" or $words.1 == "palette" or $words.1 == "pal") {
                return (__dotfiles_dot_matches $__dotfiles_dot_palettes $prefix)
            }
            if ($words.1 == "separator" or $words.1 == "sep") {
                return (__dotfiles_dot_matches $__dotfiles_dot_separators $prefix)
            }
            return []
        }
        if $count == 4 and ($words.1 == "powerline" or $words.1 == "nerd") {
            return (__dotfiles_dot_matches $__dotfiles_dot_separators $prefix)
        }
        return []
    }

    if ($action == "local" or $action == "lo") {
        if $count == 2 {
            return (__dotfiles_dot_matches $__dotfiles_dot_local_actions $prefix)
        }
        return []
    }

    if $action == "path" {
        return (__dotfiles_dot_matches [--check --raw --help -h] $prefix)
    }
    if ($action == "update" or $action == "up") {
        return (__dotfiles_dot_matches [--dry-run --help -h] $prefix)
    }

    []
}

let __dotfiles_prev_external_completer = ($env.config.completions.external.completer? | default null)

$env.config.completions.external.completer = {|place|
    let spans = (if ($place | describe) =~ "record" { $place.command } else { $place })
    if (($spans | length) > 0) and ($spans.0 == "dot") {
        __dotfiles_dot_complete $spans
    } else if ($__dotfiles_prev_external_completer != null) {
        do $__dotfiles_prev_external_completer $place
    } else {
        null
    }
}
