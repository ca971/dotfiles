# ═══════════════════════════════════════════════════════════════════════════
# @file        shells/nushell/env.nu
# @description Nushell environment bootstrap and shared environment
#              conversion.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         shells/shared/env.sh
# ═══════════════════════════════════════════════════════════════════════════

# ── Dotfiles ─────────────────────────────────────────────────────────────────
$env.DOTFILES_DIR = ($env | get -o DOTFILES_DIR | default ([$nu.home-dir "dotfiles"] | path join))

# ── XDG ──────────────────────────────────────────────────────────────────────
$env.XDG_CONFIG_HOME = ($env | get -o XDG_CONFIG_HOME | default ([$nu.home-dir ".config"] | path join))
$env.XDG_DATA_HOME = ($env | get -o XDG_DATA_HOME | default ([$nu.home-dir ".local" "share"] | path join))
$env.XDG_CACHE_HOME = ($env | get -o XDG_CACHE_HOME | default ([$nu.home-dir ".cache"] | path join))
$env.XDG_STATE_HOME = ($env | get -o XDG_STATE_HOME | default ([$nu.home-dir ".local" "state"] | path join))

# ── Shared environment ──────────────────────────────────────────────────────
let __dotfiles_env = (
  ^bash --noprofile --norc -c 'source "$1" || exit 1; if [ -r "$2" ]; then source "$2" || exit 1; fi; exec python3 "$3" "$1" "$2"' _ ($env.DOTFILES_DIR | path join "shells/shared/env.generated.sh") ($env.DOTFILES_DIR | path join "local/local.env") ($env.DOTFILES_DIR | path join "scripts/print-env-json.py")
  | from json
)
load-env $__dotfiles_env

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

# ── Shared env vars (read from POSIX file) ───────────────────────────────────
# Nushell can't source POSIX sh — we set the critical ones directly
$env.EDITOR = (if (which nvim | is-not-empty) { "nvim" } else if (which vim | is-not-empty) { "vim" } else { "vi" })
$env.VISUAL = $env.EDITOR
$env.LANG = "en_US.UTF-8"
$env.COLORTERM = "truecolor"
$env.BAT_THEME = "Catppuccin Mocha"
$env.GNUPGHOME = ($env | get -o GNUPGHOME | default ([$env.XDG_DATA_HOME "gnupg"] | path join))
$env.RIPGREP_CONFIG_PATH = ([$env.XDG_CONFIG_HOME "ripgrep" "config"] | path join)
$env.DOCKER_BUILDKIT = "1"
$env.GH_NO_UPDATE_NOTIFIER = "1"
$env.HOMEBREW_NO_ANALYTICS = "1"

# ── Starship ─────────────────────────────────────────────────────────────────
if (which starship | is-not-empty) {
  $env.STARSHIP_CACHE = ([$env.XDG_CACHE_HOME "starship"] | path join)
  mkdir $env.STARSHIP_CACHE
  $env.STARSHIP_SHELL = "nu"

  if ($env | get -o SSH_CONNECTION | is-not-empty) {
    $env.STARSHIP_CONFIG = ([$env.DOTFILES_DIR "themes" "starship-minimal.toml"] | path join)
  } else {
    $env.STARSHIP_CONFIG = ([$env.DOTFILES_DIR "themes" "starship-powerline.toml"] | path join)
  }

  $env.PROMPT_COMMAND = {|| ^starship prompt --cmd-duration $env.CMD_DURATION_MS $"--status=($env.LAST_EXIT_CODE)" --terminal-width (term size).columns }
  $env.PROMPT_COMMAND_RIGHT = {|| "" }
  $env.PROMPT_INDICATOR = ""
}

# ── Tool inits (pre-generate for config.nu) ──────────────────────────────────
let nu_cache = $nu.default-config-dir
mkdir $nu_cache

if (which zoxide | is-not-empty) { ^zoxide init nushell --cmd cd | save --force ([$nu_cache "zoxide.nu"] | path join) } else { "" | save --force ([$nu_cache "zoxide.nu"] | path join) }
if (which atuin | is-not-empty) { do { ^atuin init nu --disable-up-arrow } | complete | get stdout | save --force ([$nu_cache "atuin.nu"] | path join) } else { "" | save --force ([$nu_cache "atuin.nu"] | path join) }
if (which carapace | is-not-empty) { ^carapace _carapace nushell | save --force ([$nu_cache "carapace.nu"] | path join) } else { "" | save --force ([$nu_cache "carapace.nu"] | path join) }
