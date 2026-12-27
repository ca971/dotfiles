# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/helpers.nu
# @description Nushell port of the zsh/fish helper subset: strings, dates,
#              encoding, clipboard, paths and small terminal utilities.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/_helpers.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

# ── Strings ──────────────────────────────────────────────────────────────────

# Convert a string to lowercase.
def lowercase [text?: string] {
    if $text == null { $in | str lowercase } else { $text | str lowercase }
}

# Convert a string to uppercase.
def uppercase [text?: string] {
    if $text == null { $in | str uppercase } else { $text | str uppercase }
}

# Trim leading and trailing whitespace from a string.
def trim [text?: string] {
    if $text == null { $in | str trim } else { $text | str trim }
}

# Count the number of characters in a string (UTF-8 aware).
def strlen [text?: string] {
    if $text == null { $in | str length } else { $text | str length }
}

# Repeat a string N times.
def repeat_str [text: string, count: int = 1] {
    if $count <= 0 { return "" }
    0..<($count) | each { $text } | str join
}

# Generate a separator line of a given character and width.
def separator [char: string = "─", width?: int] {
    let columns = if $width == null {
        try { term size | get columns } catch { 80 }
    } else {
        $width
    }
    print ("" | fill -w $columns -c $char)
}

# ── Date / time ──────────────────────────────────────────────────────────────

# Get the current ISO 8601 timestamp.
def now_iso [] {
    date now | format date "%Y-%m-%dT%H:%M:%S%z"
}

# Get the current Unix timestamp (seconds).
def now_unix [] {
    date now | format date "%s" | into int
}

# Convert a Unix timestamp (seconds) to a human-readable date.
def from_unix [timestamp: int] {
    $timestamp * 1_000_000_000 | into datetime | format date "%Y-%m-%d %H:%M:%S"
}

# Show a human-readable time difference from now.
def time_ago [timestamp: int] {
    let now = (date now | format date "%s" | into int)
    let diff = ($now - $timestamp)
    if $diff < 60 {
        $"($diff)s ago"
    } else if $diff < 3600 {
        $"($diff // 60)m ago"
    } else if $diff < 86400 {
        $"($diff // 3600)h ago"
    } else if $diff < 604800 {
        $"($diff // 86400)d ago"
    } else {
        $"($diff // 604800)w ago"
    }
}

# ── Encoding ─────────────────────────────────────────────────────────────────

# URL-encode a string.
def urlencode [text?: string] {
    if $text == null { $in | url encode } else { $text | url encode }
}

# URL-decode a string.
def urldecode [text?: string] {
    if $text == null { $in | url decode } else { $text | url decode }
}

# Base64-encode a string, stdin, or a file (`-f <file>`).
def b64encode [text?: string, --file (-f): path] {
    if $file != null {
        open --raw $file | encode base64
    } else if $text != null {
        $text | encode base64
    } else {
        $in | encode base64
    }
}

# Base64-decode a string or stdin.
def b64decode [text?: string] {
    let encoded = if $text == null { $in } else { $text }
    $encoded | str trim | decode base64 | decode utf-8
}

# Pretty-print JSON from a string, a file, or stdin.
def jsonpp [input?: string] {
    let text = if $input == null {
        $in
    } else if ($input | path exists) {
        open --raw $input
    } else {
        $input
    }
    $text | from json | to json --indent 2
}

# ── Misc ─────────────────────────────────────────────────────────────────────

# Generate a random password (default: 24 alphanumeric characters).
def genpass [length: int = 24] {
    if $length < 8 {
        error make {msg: "usage: genpass [length >= 8]"}
    }
    random chars --length $length
}

# Generate a UUID v4 (alias of the complex `uuid` command).
def genuuid [] { random uuid }

# Serve the current directory over HTTP.
def serve [port: int = 8000, ...args: string] {
    if (which python3 | is-empty) {
        error make {msg: "serve: python3 is required"}
    }
    let has_bind = ($args | any {|arg| $arg == "--bind" or ($arg | str starts-with "--bind=")})
    print $"Serving ($env.PWD) on http://127.0.0.1:($port)"
    if $has_bind {
        ^python3 -m http.server $port ...$args
    } else {
        ^python3 -m http.server $port --bind 127.0.0.1 ...$args
    }
}

# Show a countdown timer.
def countdown [secs: int, message: string = "Time's up!"] {
    mut remaining = $secs
    while $remaining > 0 {
        let minutes = (($remaining // 60) | fill -w 2 -a r -c "0")
        let seconds = (($remaining mod 60) | fill -w 2 -a r -c "0")
        print -n $"\r  ⏱  ($minutes):($seconds) "
        sleep 1sec
        $remaining -= 1
    }
    print $"\r  🔔 ($message)"
}

# ── Clipboard ────────────────────────────────────────────────────────────────

# Copy text (or stdin) to the system clipboard.
def clip [text?: string] {
    let value = if $text == null { $in } else { $text }
    if $nu.os-info.name == "macos" {
        $value | ^pbcopy
    } else if (which wl-copy | is-not-empty) {
        $value | ^wl-copy
    } else if (which xclip | is-not-empty) {
        $value | ^xclip -selection clipboard
    } else if (which xsel | is-not-empty) {
        $value | ^xsel --clipboard --input
    } else if (which clip.exe | is-not-empty) {
        $value | ^clip.exe
    } else {
        error make {msg: "No clipboard tool found (install xclip, xsel, or wl-copy)"}
    }
}

# Paste text from the system clipboard.
def paste_clip [] {
    if $nu.os-info.name == "macos" {
        ^pbpaste
    } else if (which wl-paste | is-not-empty) {
        ^wl-paste
    } else if (which xclip | is-not-empty) {
        ^xclip -selection clipboard -o
    } else if (which xsel | is-not-empty) {
        ^xsel --clipboard --output
    } else if (which powershell.exe | is-not-empty) {
        ^powershell.exe -NoProfile -Command Get-Clipboard
    } else {
        error make {msg: "No clipboard tool found"}
    }
}

# Copy the current working directory path to the clipboard.
def cpwd [] {
    $env.PWD | clip
    print $"Copied to clipboard: ($env.PWD)"
}

# Copy a file's content to the clipboard.
def cpfile [file: path] {
    if not ($file | path exists) {
        error make {msg: $"File not found: ($file)"}
    }
    open --raw $file | clip
    print $"File content copied: ($file)"
}

# ── Paths / Git ──────────────────────────────────────────────────────────────

# Get the absolute/real path of a file or directory (resolves symlinks).
def realpath_safe [target: path] {
    $target | path expand
}

# Check if a path is inside a Git repository.
def is_git_repo [dir?: path] {
    let target = if $dir == null { $env.PWD } else { $dir }
    let res = (^git -C $target rev-parse --is-inside-work-tree | complete)
    $res.exit_code == 0
}

# Get the root directory of the current Git repository.
def git_root [] {
    let res = (^git rev-parse --show-toplevel | complete)
    if $res.exit_code == 0 and not ($res.stdout | str trim | is-empty) {
        $res.stdout | str trim
    } else {
        error make {msg: "Not inside a Git repository"}
    }
}

# ── Confirmation prompts ─────────────────────────────────────────────────────

# Ask the user for a yes/no confirmation; returns a bool.
def confirm [message: string = "Are you sure?", default: string = "n"] {
    let def = ($default | str lowercase)
    let prompt = if $def == "y" { $"($message) [Y/n] " } else { $"($message) [y/N] " }
    let answer = (input $prompt | str trim | str lowercase)
    if ($answer | is-empty) { $def == "y" } else { $answer == "y" }
}

# Ask the user to select from a list of options; returns the choice or null.
def choose [prompt: string, ...options: string] {
    print ""
    print $"  ($prompt)"
    print ""
    let total = ($options | length)
    for i in 0..<($total) {
        print $"  ($i + 1)) ($options | get $i)"
    }
    let choice = (input $"\n  Choice [1-($total)]: " | str trim)
    if not ($choice =~ '^[0-9]+$') { return null }
    let n = ($choice | into int)
    if $n < 1 or $n > $total { return null }
    $options | get ($n - 1)
}

# ── Command-not-found hint ───────────────────────────────────────────────────

# Suggest a package-manager install command for an unknown command
# (fish_command_not_found equivalent). Wired to the
# `$env.config.hooks.command_not_found` hook in config.nu.
def __dotfiles_command_not_found [cmd_name: string] {
    if (which brew | is-not-empty) {
        $"       hint: brew install ($cmd_name)"
    } else if (which apt | is-not-empty) {
        $"       hint: sudo apt install ($cmd_name)"
    } else if (which dnf | is-not-empty) {
        $"       hint: sudo dnf install ($cmd_name)"
    } else if (which pacman | is-not-empty) {
        $"       hint: sudo pacman -S ($cmd_name)"
    } else {
        null
    }
}
