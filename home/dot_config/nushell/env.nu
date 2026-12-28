# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/env.nu
# @description Nushell environment bootstrap and shared environment
#              conversion.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         README.md
# ═══════════════════════════════════════════════════════════════════════════

# ── Shared environment (generated natively from definitions/env.toml) ───────
source ./generated/env.nu

# ── dotfiles env vault (dot-secrets) ─────────────────────────────────────────
let __dotfiles_dot_secrets = ($env.HOME | path join ".local/bin/dot-secrets")
if ($__dotfiles_dot_secrets | path exists) {
    try {
        let __dotfiles_vault_env = (^$__dotfiles_dot_secrets export --shell json | from json)
        load-env $__dotfiles_vault_env
    } catch {
        # vault locked — run: dot-secrets unlock
    }
}

# local.env may contain arbitrary POSIX shell code. Only its exported names
# still pass through the Bash/Python bridge; the canonical environment above
# is native and no longer round-trips through another shell.
let __dotfiles_local_env = ($env.DOTFILES_DIR | path join "local/local.env")
if ($__dotfiles_local_env | path exists) {
    let __dotfiles_local_values = (
        ^bash --noprofile --norc -c 'source "$1" || exit 1; exec python3 "$2" "$1"' _ $__dotfiles_local_env ($env.DOTFILES_DIR | path join "scripts/print-env-json.py")
        | from json
    )
    load-env $__dotfiles_local_values
}

# ── PATH ─────────────────────────────────────────────────────────────────────
if (($env | get -o HOMEBREW_PREFIX | is-empty)) {
  if ("/opt/homebrew" | path exists) {
    $env.HOMEBREW_PREFIX = "/opt/homebrew"
  } else if ("/home/linuxbrew/.linuxbrew" | path exists) {
    $env.HOMEBREW_PREFIX = "/home/linuxbrew/.linuxbrew"
  } else if ("/usr/local/Homebrew" | path exists) {
    $env.HOMEBREW_PREFIX = "/usr/local"
  }
}

source ./generated/path-candidates.nu
let __dotfiles_mise_root = ($env.XDG_DATA_HOME | path join "mise")
let __dotfiles_mise_shims = ($__dotfiles_mise_root | path join "shims")
$env.PATH = (
  (dotfiles_path_candidates | append $env.PATH | uniq)
  | where {|p| ($p | is-not-empty) and ($p | str starts-with "/") and ($p | path exists) and not (($p | str contains "/mise/installs/") or ($p | str contains "/mise/rust-proxies/") or (($p | str starts-with $__dotfiles_mise_root) and ($p != $__dotfiles_mise_shims))) }
)

# ── Starship ─────────────────────────────────────────────────────────────────
$env.STARSHIP_CACHE = ([$env.XDG_CACHE_HOME "starship"] | path join)
mkdir $env.STARSHIP_CACHE
$env.STARSHIP_SHELL = "nu"

let __dotfiles_starship_theme = (try {
  ^sh ($env.DOTFILES_DIR | path join "themes/starship-selector.sh") --print-theme | str trim
} catch { "" })
let __dotfiles_starship_config = (try {
  ^sh ($env.DOTFILES_DIR | path join "themes/starship-selector.sh") --print-config | str trim
} catch { "" })
if ($__dotfiles_starship_theme | is-not-empty) {
  $env.STARSHIP_THEME = $__dotfiles_starship_theme
}
if ($__dotfiles_starship_config | is-not-empty) {
  $env.STARSHIP_CONFIG = $__dotfiles_starship_config
}

if (which starship | is-not-empty) {
  $env.PROMPT_COMMAND = {|| ^starship prompt --cmd-duration $env.CMD_DURATION_MS $"--status=($env.LAST_EXIT_CODE)" --terminal-width (term size).columns }
  $env.PROMPT_COMMAND_RIGHT = {|| "" }
  $env.PROMPT_INDICATOR = ""
}

# ── Tool init cache ──────────────────────────────────────────────────────────
# Regenerate only when the resolved tool paths change, instead of spawning
# zoxide/Atuin/carapace on every startup.
let __dotfiles_tool_cache = ($nu.cache-dir | path join "dotfiles")
if not ($__dotfiles_tool_cache | path exists) {
  mkdir $__dotfiles_tool_cache
}
let __dotfiles_tool_init = ($__dotfiles_tool_cache | path join "tool-inits.nu")
let __dotfiles_tool_stamp_file = ($__dotfiles_tool_cache | path join "tool-inits.stamp")

let __dotfiles_zoxide = (which zoxide | get -o path.0 | default "")
let __dotfiles_atuin = (which atuin | get -o path.0 | default "")
let __dotfiles_carapace = (which carapace | get -o path.0 | default "")
let __dotfiles_tool_stamp = ([$__dotfiles_zoxide $__dotfiles_atuin $__dotfiles_carapace] | str join (char newline))
let __dotfiles_cached_stamp = (if ($__dotfiles_tool_stamp_file | path exists) { open --raw $__dotfiles_tool_stamp_file | str trim } else { "" })

if ($__dotfiles_tool_stamp != $__dotfiles_cached_stamp) or (not ($__dotfiles_tool_init | path exists)) {
  let __dotfiles_zoxide_init = if ($__dotfiles_zoxide | is-empty) {
    ""
  } else {
    (try { ^zoxide init nushell --cmd cd | str join (char newline) } catch { "" })
  }
  let __dotfiles_atuin_init = if ($__dotfiles_atuin | is-empty) {
    ""
  } else {
    (try { do { ^atuin init nu --disable-up-arrow } | complete | get stdout | default "" } catch { "" })
  }
  let __dotfiles_carapace_init = if ($__dotfiles_carapace | is-empty) {
    ""
  } else {
    (try { ^carapace _carapace nushell | str join (char newline) } catch { "" })
  }
  ([$__dotfiles_zoxide_init $__dotfiles_atuin_init $__dotfiles_carapace_init] | str join (char newline)) | save --force $__dotfiles_tool_init
  $__dotfiles_tool_stamp | save --force $__dotfiles_tool_stamp_file
}
