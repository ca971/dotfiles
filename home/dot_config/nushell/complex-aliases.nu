# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/complex-aliases.nu
# @description Complex aliases from definitions/aliases.toml ported to
#              Nushell as commands (they need arguments, pipes or `cd`).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         definitions/aliases.toml, shells/bash/complex-aliases.bash
# ═══════════════════════════════════════════════════════════════════════════

# ── General ──────────────────────────────────────────────────────────────────

# Reload the current shell.
def reload [] { exec nu }

# ── Navigation ───────────────────────────────────────────────────────────────

# cd to the XDG config directory.
def --env cdc [] {
    let dir = ($env | get -o XDG_CONFIG_HOME | default "")
    if ($dir | is-empty) {
        cd ($env.HOME | path join ".config")
    } else {
        cd $dir
    }
}

# cd to the dotfiles directory.
def --env cdz [] {
    let dir = ($env | get -o DOTFILES_DIR | default "")
    if ($dir | is-empty) {
        cd ($env.HOME | path join "dev" "src" "github.com" "ca971" "dotfiles")
    } else {
        cd $dir
    }
}

# ── System ───────────────────────────────────────────────────────────────────

# Search running processes (case-insensitive).
def psg [...pattern: string] {
    ^ps aux | ^grep -v grep | ^grep -i ...$pattern
}

# Show the top memory-consuming processes (macOS and Linux).
def topmem [limit: int = 20] {
    ^ps -Ao pid=,pcpu=,pmem=,comm=
    | lines
    | parse -r '^\s*(?P<pid>\d+)\s+(?P<cpu>[\d.]+)\s+(?P<mem>[\d.]+)\s+(?P<command>.+)$'
    | update cpu { into float }
    | update mem { into float }
    | sort-by mem --reverse
    | first $limit
    | select pid cpu mem command
    | rename PID CPU MEM COMMAND
}

# Show the top CPU-consuming processes (macOS and Linux).
def topcpu [limit: int = 20] {
    ^ps -Ao pid=,pcpu=,pmem=,comm=
    | lines
    | parse -r '^\s*(?P<pid>\d+)\s+(?P<cpu>[\d.]+)\s+(?P<mem>[\d.]+)\s+(?P<command>.+)$'
    | update cpu { into float }
    | update mem { into float }
    | sort-by cpu --reverse
    | first $limit
    | select pid cpu mem command
    | rename PID CPU MEM COMMAND
}

# Show filesystem usage (`df -h --total` is GNU-only, fall back to `df -h`).
def usage [] {
    let gnu = (^df -h --total | complete)
    if $gnu.exit_code == 0 { $gnu.stdout } else { ^df -h }
}

# ── Encoding ─────────────────────────────────────────────────────────────────

# Generate a UUID v4.
def uuid [] { random uuid }

# ── Misc ─────────────────────────────────────────────────────────────────────

# Show the size of the current directory.
def dirsize [path: path = "."] { ^du -sh $path }

# ── Dev directories ──────────────────────────────────────────────────────────

# Resolve $DEV_HOME with the same ~/dev fallback as generated/env.nu.
def _dev_root [] {
    let base = ($env | get -o DEV_HOME | default "")
    if ($base | is-empty) { $env.HOME | path join "dev" } else { $base }
}

def --env dev [] { cd (_dev_root) }
def --env work [] { cd (_dev_root | path join "projects" "work") }
def --env lab [] { cd (_dev_root | path join "lab") }
def --env infra [] { cd (_dev_root | path join "infra") }
def --env dt [] { cd (_dev_root | path join "src" "github.com" "ca971" "dotfiles") }

# ── eza ──────────────────────────────────────────────────────────────────────

# List symlinks.
def lnk [...args: string] {
    ^eza --icons=auto --color=auto -la --header --time-style=relative ...$args | ^rg '\->'
}

# ── Git ──────────────────────────────────────────────────────────────────────

# Git log graph across all branches.
def glg [...args: string] {
    let format = '%C(auto)%h%d %s %C(dim)(%ar) %C(blue)<%an>%Creset'
    ^git log --graph $"--pretty=format:($format)" --all ...$args
}

# ── Homebrew / mise / apt / dnf ──────────────────────────────────────────────

# Update, upgrade and clean up Homebrew.
def brewup [] {
    ^brew update
    ^brew upgrade
    ^brew cleanup --prune=7
}

# Reinstall the latest Ruby with mise.
def ruby-fix [] {
    ^mise uninstall ruby@latest
    ^mise install ruby@latest
}

# Update and upgrade Debian packages.
def aptup [] {
    ^sudo apt update
    ^sudo apt upgrade -y
}

# Update and full-upgrade Debian packages.
def aptfull [] {
    ^sudo apt update
    ^sudo apt full-upgrade -y
}

# Clean up Debian packages.
def aptclean [] {
    ^sudo apt autoremove -y
    ^sudo apt autoclean
}

# Clean up Fedora packages.
def dnfclean [] {
    ^sudo dnf clean all
    ^sudo dnf autoremove -y
}
