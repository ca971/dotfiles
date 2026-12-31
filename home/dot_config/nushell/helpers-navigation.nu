# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/helpers-navigation.nu
# @description Nushell port of the navigation helpers (functions/navigation.zsh
#              and home/dot_config/fish/functions/*.fish): project jumping,
#              fuzzy directories, directory history and stack navigation.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/navigation.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

# ── Project navigation ──────────────────────────────────────────────────────

# Jump to a project directory via FZF selection.
def --env proj [] {
    let home_raw = ($env | get -o HOME | default "")
    let home = if ($home_raw | is-empty) { $nu.home-dir | into string } else { $home_raw }
    let candidates = [
        ($home | path join "dev")
        ($home | path join "projects")
        ($home | path join "Dev")
        ($home | path join "dev")
        ($home | path join "Code")
        ($home | path join "code")
        ($home | path join "Work")
        ($home | path join "work")
        ($home | path join "src")
        ($home | path join "repos")
    ]
    let existing_dirs = ($candidates | where {|d| (^test -d $d | complete).exit_code == 0 } | each {|d| $d | path expand } | uniq)

    if ($existing_dirs | is-empty) {
        error make {msg: "No project directories found"}
    }
    if (which fzf | is-empty) {
        error make {msg: "fzf required for interactive project selection"}
    }

    let found = (^find ...$existing_dirs -maxdepth 5 -type d -name ".git" | complete)
    let git_dirs = ($found.stdout | lines | each {|p| $p | str replace -r '/\.git$' '' } | sort)
    let input = ($git_dirs | str join (char nl))
    let res = ($input | ^fzf --header '📂 Select project' --preview 'eza --icons --tree --level=1 --color=always {} 2>/dev/null || ls -la {}' --preview-window 'right:40%' | complete)
    let project = ($res.stdout | str trim)

    if ($project | is-not-empty) {
        cd $project
    }
}

# Create a new project directory with standard structure.
def --env mkproj [name?: any, base?: any] {
    let name = ($name | default "" | into string)
    let base_arg = ($base | default "" | into string)
    if ($name | is-empty) {
        error make {msg: "usage: mkproj <project-name> [base-dir]"}
    }
    let home_raw = ($env | get -o HOME | default "")
    let home = if ($home_raw | is-empty) { $nu.home-dir | into string } else { $home_raw }
    let base = if ($base_arg | is-empty) { $home | path join "dev" | path join "src" } else { $base_arg }

    let project_dir = ($base | path join $name)
    ^mkdir -p ($project_dir | path join "src") ($project_dir | path join "docs") ($project_dir | path join "tests") ($project_dir | path join "scripts")
    cd $project_dir

    if (which git | is-not-empty) {
        ^git init
        let readme = $"# ($name)\n\n## Getting Started\n"
        $readme | save --force --raw "README.md"
        ^git add README.md
        try { ^git commit -m "chore: initial commit" } catch { }
    }

    print $"Project created: ($project_dir)"
}

# ── Smart directory navigation ──────────────────────────────────────────────

# Navigate up to a parent directory by name.
def --env upfind [target?: any] {
    let target = ($target | default "" | into string)
    if ($target | is-empty) {
        error make {msg: "usage: upfind <dir-name>"}
    }

    mut dir = $env.PWD
    while $dir != "/" {
        let base = ($dir | path basename)
        if $base == $target {
            cd $dir
            return
        }
        $dir = ($dir | path dirname)
    }
    error make {msg: $"Directory not found in parents: ($target)"}
}

# Navigate to the Git root directory.
def --env cdroot [] {
    let res = (^git rev-parse --show-toplevel | complete)
    let root = ($res.stdout | str trim)
    if (($res.exit_code == 0) and ($root | is-not-empty)) {
        cd $root
    } else {
        error make {msg: "Not inside a Git repository"}
    }
}

# Go back N directories.
def --env back [count?: any] {
    let count_arg = ($count | default "" | into string)
    let n = if ($count_arg | is-empty) { 1 } else { $count_arg | into int }
    if $n <= 0 {
        return
    }
    let path = (0..<($n) | each { "../" } | str join)
    cd $path
}

# ── Directory stack ─────────────────────────────────────────────────────────

# Show the directory stack with FZF selection.
# Nushell has no dirprev list; this uses the active directory plus OLDPWD, or
# the std/dirs DIRS_LIST when that module is in use.
def --env dstack [] {
    let dl = ($env | get -o DIRS_LIST)
    let entries = if (($dl | describe) == "list") {
        let pos = ($env | get -o DIRS_POSITION | default 0 | into int)
        if (($pos >= 0) and ($pos < ($dl | length))) {
            $dl | update $pos $env.PWD
        } else {
            $dl
        }
    } else {
        let old = ($env | get -o OLDPWD | default "")
        if (($old | is-not-empty) and ($old != $env.PWD)) {
            [$env.PWD $old]
        } else {
            [$env.PWD]
        }
    }

    if (which fzf | is-empty) {
        let n = ($entries | length)
        for i in 0..<($n) {
            let d = ($entries | get $i)
            print (($i | into string) + (char tab) + $d)
        }
        return
    }

    let input = ($entries | str join (char nl))
    let res = ($input | ^fzf --header '📚 Directory stack' --preview 'eza --icons --tree --level=1 --color=always {} 2>/dev/null || ls {}' | complete)
    let dir = ($res.stdout | str trim)

    if ($dir | is-not-empty) {
        cd $dir
    }
}

# ── Fuzzy navigation ────────────────────────────────────────────────────────

# Fuzzy cd: type a partial path and jump to it.
def --env fcd [query?: any, search_dir?: any] {
    let query = ($query | default "" | into string)
    let search_arg = ($search_dir | default "" | into string)
    if (which fzf | is-empty) {
        error make {msg: "fzf required for fuzzy cd"}
    }
    let search_dir = if ($search_arg | is-empty) { "." } else { $search_arg }

    let use_fd = (which fd | is-not-empty)
    let candidates = if $use_fd {
        let res = (^fd --type d --hidden --follow --exclude .git --max-depth 5 . $search_dir | complete)
        ($res.stdout | lines | where {|l| $l | is-not-empty })
    } else {
        let res = (^find $search_dir -type d -maxdepth 5 | complete)
        ($res.stdout | lines | where {|l| $l | is-not-empty })
    }
    let input = ($candidates | str join (char nl))

    let res = if $use_fd {
        ($input | ^fzf --query $query --header '📂 Fuzzy cd' --preview 'eza --icons --tree --level=1 --color=always {} 2>/dev/null || ls {}' | complete)
    } else {
        ($input | ^fzf --query $query --header '📂 Fuzzy cd' | complete)
    }
    let dir = ($res.stdout | str trim)

    if ($dir | is-not-empty) {
        cd $dir
    }
}

# Open a recent directory from directory history via FZF.
def --env recent [] {
    if (which fzf | is-empty) {
        dstack
        return
    }

    if (which zoxide | is-not-empty) {
        let zr = (^zoxide query --list --score | complete)
        let dirs = ($zr.stdout | lines | where {|l| $l | is-not-empty } | each {|l| $l | str replace -r '^\s*\S+\s+' '' })
        let input = ($dirs | str join (char nl))
        let res = ($input | ^fzf --header '🕐 Recent directories' --preview 'eza --icons --tree --level=1 --color=always {} 2>/dev/null || ls {}' | complete)
        let dir = ($res.stdout | str trim)
        if ($dir | is-not-empty) {
            cd $dir
        }
    } else {
        dstack
    }
}
