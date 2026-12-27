# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/helpers-fileops.nu
# @description Nushell port of the file-operation helpers (functions/file-ops.zsh
#              and home/dot_config/fish/functions/*.fish): backups, swaps,
#              secure delete, bulk renames, file info, diffs and scratch files.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/file-ops.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

# ── Backup & restore ────────────────────────────────────────────────────────

# Create a timestamped backup of a file or directory.
def backup [target?: any] {
    let target = ($target | default "" | into string)
    if ($target | is-empty) {
        error make {msg: "usage: backup <file-or-dir>"}
    }
    if not ($target | path exists) {
        error make {msg: $"Not found: ($target)"}
    }

    let timestamp = (date now | format date "%Y%m%d_%H%M%S")
    let backup_path = $"($target).bak.($timestamp)"
    ^cp -a -- $target $backup_path
    print $"Backup created: ($backup_path)"
}

# Swap the names of two files.
def swap [a?: any, b?: any] {
    let a = ($a | default "" | into string)
    let b = ($b | default "" | into string)
    if (($a | is-empty) or ($b | is-empty)) {
        error make {msg: "usage: swap <file1> <file2>"}
    }
    if not (($a | path exists) and ($b | path exists)) {
        error make {msg: "Both files must exist"}
    }

    let tmp_res = (^mktemp $"($a).swap.XXXXXX" | complete)
    if $tmp_res.exit_code != 0 {
        print -e -n $tmp_res.stderr
        error make {msg: "swap: mktemp failed"}
    }
    let tmp = ($tmp_res.stdout | str trim)

    ^mv -- $a $tmp
    ^mv -- $b $a
    ^mv -- $tmp $b
    print $"Swapped: ($a) ↔ ($b)"
}

# ── Secure operations ───────────────────────────────────────────────────────

# Securely delete a file by overwriting it with random data first.
def secure_delete [file?: any] {
    let file = ($file | default "" | into string)
    if ($file | is-empty) {
        error make {msg: "usage: secure_delete <file>"}
    }
    if (^test -f $file | complete).exit_code != 0 {
        error make {msg: $"File not found: ($file)"}
    }

    if not (confirm $"Securely delete ($file)? \(UNRECOVERABLE\)") {
        return
    }

    if (which shred | is-not-empty) {
        ^shred -vfz -n 3 $file
    } else {
        # Fallback: overwrite the file in place with random data.
        let wc = (^wc -c -- $file | complete)
        let size = ($wc.stdout | str trim | str replace -r '\s+.*$' '' | into int)
        let dd = (^dd if=/dev/urandom $"of=($file)" bs=1 $"count=($size)" conv=notrunc | complete)
        if $dd.exit_code != 0 {
            print -e -n $dd.stderr
            error make {msg: $"secure_delete: overwrite failed for ($file)"}
        }
    }

    ^rm -f $file
    print $"Securely deleted: ($file)"
}

# ── Bulk operations ─────────────────────────────────────────────────────────

# Bulk rename files in one directory by replacing a substring of their names.
def bulk_rename [search?: any, replace?: any, dir?: any] {
    let search = ($search | default "" | into string)
    let replace = ($replace | default "" | into string)
    let dir_raw = ($dir | default "" | into string)
    if (($search | is-empty) or ($replace | is-empty)) {
        error make {msg: "usage: bulk_rename <search> <replace> [dir]"}
    }
    let dir = if ($dir_raw | is-empty) { "." } else { $dir_raw }

    let found = (^find $dir -maxdepth 1 -name $"*($search)*" -not -name ".*" | complete)
    let files = ($found.stdout | lines | where {|l| $l | is-not-empty })

    if ($files | is-empty) {
        print $"No files matching: *($search)*"
        return
    }

    print "  Files to rename:"
    for f in $files {
        let newname = ($f | str replace -a $search $replace)
        let old_base = ($f | path basename)
        let new_base = ($newname | path basename)
        print $"    ($old_base) → ($new_base)"
    }

    if (confirm "Apply rename?") {
        for f in $files {
            let newname = ($f | str replace -a $search $replace)
            ^mv -- $f $newname
        }
        print "Rename complete"
    }
}

# Change file extensions in bulk in one directory.
def change_ext [old_ext?: any, new_ext?: any, dir?: any] {
    let old_ext = ($old_ext | default "" | into string)
    let new_ext = ($new_ext | default "" | into string)
    let dir_raw = ($dir | default "" | into string)
    if (($old_ext | is-empty) or ($new_ext | is-empty)) {
        error make {msg: "usage: change_ext <old_ext> <new_ext> [dir]"}
    }
    let dir = if ($dir_raw | is-empty) { "." } else { $dir_raw }
    let suffix = $".($old_ext)"

    let entries = (try { ls -a $dir | get name } catch { [] })
    let files = ($entries | where {|f|
        let base = ($f | path basename)
        ($base | str ends-with $suffix) and (not ($base | str starts-with "."))
    })

    mut count = 0
    for f in $files {
        let total = ($f | str length)
        let cut = ($suffix | str length)
        let base = ($f | str substring 0..<($total - $cut))
        let target = $"($base).($new_ext)"
        ^mv -- $f $target
        $count += 1
    }
    print $"Renamed ($count) files: .($old_ext) → .($new_ext)"
}

# ── File information ────────────────────────────────────────────────────────

# Show detailed information about a file (type, size, permissions, etc.).
def fileinfo [file?: any] {
    let file = ($file | default "" | into string)
    if ($file | is-empty) {
        error make {msg: "usage: fileinfo <file>"}
    }
    if not ($file | path exists) {
        error make {msg: $"Not found: ($file)"}
    }

    print ""
    print $"  📄 File Info: ($file)"
    print "  ─────────────────────────────────"

    let ftype = ((^file -b -- $file | complete).stdout | str trim)
    let mime = ((^file -b --mime-type -- $file | complete).stdout | str trim)
    print $"  Type:      ($ftype)"
    print $"  MIME:      ($mime)"

    # Prefer BSD stat on Darwin unless GNU coreutils stat shadows it.
    let stat_version = (^stat --version | complete)
    let gnu_stat = (($stat_version.exit_code == 0) and ($stat_version.stdout | str contains "GNU"))
    let bsd_stat = (not $gnu_stat)

    if (^test -f $file | complete).exit_code == 0 {
        let wc_size = (^wc -c -- $file | complete)
        let size = ($wc_size.stdout | str trim | str replace -r '\s+.*$' '' | into int)
        let human = if (which numfmt | is-not-empty) {
            let out = ((^numfmt --to=iec $size | complete).stdout | str trim)
            if ($out | is-empty) { $"($size)B" } else { $out }
        } else {
            $"($size)B"
        }
        print $"  Size:      ($human) \(($size) bytes\)"

        let line_count = ((^wc -l -- $file | complete).stdout | str trim | str replace -r '\s+.*$' '')
        let word_count = ((^wc -w -- $file | complete).stdout | str trim | str replace -r '\s+.*$' '')
        print $"  Lines:     ($line_count)"
        print $"  Words:     ($word_count)"
        let encoding = ((^file -b --mime-encoding -- $file | complete).stdout | str trim)
        print $"  Encoding:  ($encoding)"
    }

    if $bsd_stat {
        let perms = ((^stat -f '%Sp (%Lp)' $file | complete).stdout | str trim)
        let owner = ((^stat -f '%Su' $file | complete).stdout | str trim)
        let group = ((^stat -f '%Sg' $file | complete).stdout | str trim)
        let modified = ((^stat -f '%Sm' -t '%Y-%m-%d %H:%M:%S' $file | complete).stdout | str trim)
        print $"  Perms:     ($perms)"
        print $"  Owner:     ($owner):($group)"
        print $"  Modified:  ($modified)"
    } else {
        let perms_a = ((^stat --printf=%A $file | complete).stdout | str trim)
        let perms_o = ((^stat --printf=%a $file | complete).stdout | str trim)
        let owner = ((^stat --printf=%U $file | complete).stdout | str trim)
        let group = ((^stat --printf=%G $file | complete).stdout | str trim)
        let modified = ((^stat --printf=%y $file | complete).stdout | str trim | split row "." | first)
        print $"  Perms:     ($perms_a) \(($perms_o)\)"
        print $"  Owner:     ($owner):($group)"
        print $"  Modified:  ($modified)"
    }

    if (^test -L $file | complete).exit_code == 0 {
        let target = ((^readlink -f $file | complete).stdout | str trim)
        print $"  Symlink→:  ($target)"
    }

    print "  ─────────────────────────────────"
    print ""
}

# Compare two files with delta, bat or diff.
def compare [a?: any, b?: any] {
    let a = ($a | default "" | into string)
    let b = ($b | default "" | into string)
    if (($a | is-empty) or ($b | is-empty)) {
        error make {msg: "usage: compare <file1> <file2>"}
    }

    if (which delta | is-not-empty) {
        let res = (^delta $a $b | complete)
        if ($res.stdout | is-not-empty) { print -n $res.stdout }
        if ($res.stderr | is-not-empty) { print -e -n $res.stderr }
        return
    }

    if (which diff | is-empty) {
        error make {msg: "compare: diff is required."}
    }

    if (which bat | is-not-empty) {
        let res = (^diff -u $a $b | complete)
        if ($res.stderr | is-not-empty) { print -e -n $res.stderr }
        if ($res.stdout | is-not-empty) {
            $res.stdout | ^bat --language diff
        }
        return
    }

    let res = (^diff -u --color $a $b | complete)
    if ($res.stdout | is-not-empty) { print -n $res.stdout }
    if ($res.stderr | is-not-empty) { print -e -n $res.stderr }
}

# ── Quick file creation ─────────────────────────────────────────────────────

# Create a file with content from the arguments (parents are created too).
def mkfile [file?: any, ...content: any] {
    let file = ($file | default "" | into string)
    if ($file | is-empty) {
        error make {msg: "usage: mkfile <file> [content]"}
    }
    let body = ($content | each {|c| $c | into string } | str join " ")
    let parent = ($file | path dirname)
    if ($parent | is-not-empty) {
        ^mkdir -p $parent
    }

    if ($body | is-not-empty) {
        ($body + (char nl)) | save --force --raw $file
    } else {
        ^touch $file
    }
    print $"Created: ($file)"
}

# Create a temporary file, open it in $EDITOR (default nvim) and print its path.
def tmpfile [ext?: any] {
    let ext_raw = ($ext | default "" | into string)
    let ext = if ($ext_raw | is-empty) { "txt" } else { $ext_raw }

    let tmp_res = (^mktemp $"/tmp/scratch-XXXXXX.($ext)" | complete)
    if $tmp_res.exit_code != 0 {
        print -e -n $tmp_res.stderr
        error make {msg: "tmpfile: mktemp failed"}
    }
    let tmp = ($tmp_res.stdout | str trim)

    let editor_raw = ($env | get -o EDITOR | default "")
    let editor = if ($editor_raw | is-empty) { "nvim" } else { $editor_raw }
    if (which $editor | is-empty) {
        error make {msg: $"tmpfile: editor not found: ($editor)"}
    }

    try { ^$editor $tmp } catch { }
    print $tmp
}
