# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/helpers-archive.nu
# @description Nushell port of the archive helpers (functions/archive.zsh and
#              home/dot_config/fish/functions/*.fish): a unified extractor,
#              compressor, archive listing and archive information.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/archive.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

# ── Universal extractor ─────────────────────────────────────────────────────

# Extract any archive format automatically (tar.*, zip, 7z, rar, gz, bz2,
# xz, zst, deb, rpm, iso, dmg).
def extract [archive?: any, target_dir?: any] {
    let archive = ($archive | default "" | into string)
    let target_raw = ($target_dir | default "" | into string)
    if ($archive | is-empty) {
        error make {msg: "usage: extract <archive> [target-dir]"}
    }
    let target_dir = if ($target_raw | is-empty) { "." } else { $target_raw }

    if (^test -f $archive | complete).exit_code != 0 {
        error make {msg: $"File not found: ($archive)"}
    }
    if (^test -d $target_dir | complete).exit_code != 0 {
        ^mkdir -p $target_dir
    }

    let archive_name = ($archive | path basename)
    let name = ($archive_name | str lowercase)
    print $"Extracting: ($archive_name) → ($target_dir)"

    let result = if ($name | str ends-with ".tar.gz") or ($name | str ends-with ".tgz") {
        ^tar -xzf $archive -C $target_dir | complete
    } else if ($name | str ends-with ".tar.bz2") or ($name | str ends-with ".tbz") or ($name | str ends-with ".tbz2") {
        ^tar -xjf $archive -C $target_dir | complete
    } else if ($name | str ends-with ".tar.xz") or ($name | str ends-with ".txz") {
        ^tar -xJf $archive -C $target_dir | complete
    } else if ($name | str ends-with ".tar.zst") or ($name | str ends-with ".tzst") {
        ^tar --zstd -xf $archive -C $target_dir | complete
    } else if ($name | str ends-with ".tar.lz") or ($name | str ends-with ".tlz") {
        ^tar --lzip -xf $archive -C $target_dir | complete
    } else if ($name | str ends-with ".tar.lz4") {
        ^lz4 -dc $archive | ^tar -xf - -C $target_dir | complete
    } else if ($name | str ends-with ".tar.lzma") {
        ^tar --lzma -xf $archive -C $target_dir | complete
    } else if ($name | str ends-with ".tar") {
        ^tar -xf $archive -C $target_dir | complete
    } else if ($name | str ends-with ".gz") {
        ^gunzip -k $archive | complete
    } else if ($name | str ends-with ".bz2") {
        ^bunzip2 -k $archive | complete
    } else if ($name | str ends-with ".xz") {
        ^unxz -k $archive | complete
    } else if ($name | str ends-with ".zst") {
        ^unzstd $archive | complete
    } else if ($name | str ends-with ".lz4") {
        ^lz4 -d $archive | complete
    } else if ($name | str ends-with ".lzma") {
        ^unlzma $archive | complete
    } else if ($name | str ends-with ".zip") or ($name | str ends-with ".jar") or ($name | str ends-with ".war") {
        ^unzip $archive -d $target_dir | complete
    } else if ($name | str ends-with ".7z") {
        ^7z x $archive $"-o($target_dir)" | complete
    } else if ($name | str ends-with ".rar") {
        ^unrar x $archive $target_dir | complete
    } else if ($name | str ends-with ".cab") {
        ^cabextract -d $target_dir $archive | complete
    } else if ($name | str ends-with ".deb") {
        ^dpkg-deb -x $archive $target_dir | complete
    } else if ($name | str ends-with ".rpm") {
        let archive_abs = ($archive | path expand)
        do {
            cd $target_dir
            ^rpm2cpio $archive_abs | ^cpio -idmv
        } | complete
    } else if ($name | str ends-with ".z") {
        ^uncompress $archive | complete
    } else if ($name | str ends-with ".iso") {
        if (which 7z | is-empty) {
            print -e "ISO extraction requires 7z"
            {stdout: "", stderr: "", exit_code: 1}
        } else {
            ^7z x $archive $"-o($target_dir)" | complete
        }
    } else if ($name | str ends-with ".dmg") {
        if $nu.os-info.name == "macos" {
            ^hdiutil attach $archive | complete
        } else if (which 7z | is-not-empty) {
            ^7z x $archive $"-o($target_dir)" | complete
        } else {
            print -e "DMG extraction requires hdiutil or 7z"
            {stdout: "", stderr: "", exit_code: 1}
        }
    } else {
        error make {msg: $"Unknown archive format: ($archive)"}
    }

    if ($result.stdout | is-not-empty) { print -n $result.stdout }
    if ($result.stderr | is-not-empty) { print -e -n $result.stderr }
    if $result.exit_code == 0 {
        print $"Extracted: ($archive_name)"
    } else {
        error make {msg: $"Extraction failed \(exit code: ($result.exit_code)\)"}
    }
}

# ── Universal compressor ────────────────────────────────────────────────────

# Create an archive from files/directories. Format is determined by the output
# filename extension.
def compress [output?: any, ...sources: any] {
    let output = ($output | default "" | into string)
    if ($output | is-empty) {
        error make {msg: "usage: compress <output-file> <files...>"}
    }
    let sources = ($sources | each {|s| $s | into string })
    if ($sources | is-empty) {
        error make {msg: "No source files specified"}
    }

    print $"Creating archive: ($output)"
    let name = ($output | path basename | str lowercase)

    let result = if ($name | str ends-with ".tar.gz") or ($name | str ends-with ".tgz") {
        ^tar -czf $output ...$sources | complete
    } else if ($name | str ends-with ".tar.bz2") or ($name | str ends-with ".tbz") {
        ^tar -cjf $output ...$sources | complete
    } else if ($name | str ends-with ".tar.xz") or ($name | str ends-with ".txz") {
        ^tar -cJf $output ...$sources | complete
    } else if ($name | str ends-with ".tar.zst") or ($name | str ends-with ".tzst") {
        ^tar --zstd -cf $output ...$sources | complete
    } else if ($name | str ends-with ".tar") {
        ^tar -cf $output ...$sources | complete
    } else if ($name | str ends-with ".zip") {
        ^zip -r $output ...$sources | complete
    } else if ($name | str ends-with ".7z") {
        ^7z a $output ...$sources | complete
    } else if ($name | str ends-with ".gz") {
        if (($sources | length) == 1) and ((^test -f ($sources | first) | complete).exit_code == 0) {
            let src = ($sources | first)
            let r = (^gzip -k $src | complete)
            if $r.exit_code == 0 {
                ^mv $"($src).gz" $output | complete
            } else {
                $r
            }
        } else {
            error make {msg: "gz format supports only a single file"}
        }
    } else if ($name | str ends-with ".bz2") {
        if (($sources | length) == 1) and ((^test -f ($sources | first) | complete).exit_code == 0) {
            let src = ($sources | first)
            let r = (^bzip2 -k $src | complete)
            if $r.exit_code == 0 {
                ^mv $"($src).bz2" $output | complete
            } else {
                $r
            }
        } else {
            error make {msg: "bz2 format supports only a single file"}
        }
    } else if ($name | str ends-with ".xz") {
        if (($sources | length) == 1) and ((^test -f ($sources | first) | complete).exit_code == 0) {
            let src = ($sources | first)
            let r = (^xz -k $src | complete)
            if $r.exit_code == 0 {
                ^mv $"($src).xz" $output | complete
            } else {
                $r
            }
        } else {
            error make {msg: "xz format supports only a single file"}
        }
    } else if ($name | str ends-with ".zst") {
        if (($sources | length) == 1) and ((^test -f ($sources | first) | complete).exit_code == 0) {
            ^zstd ($sources | first) -o $output | complete
        } else {
            error make {msg: "zst format supports only a single file"}
        }
    } else {
        error make {msg: $"Unknown archive format: ($output)"}
    }

    if ($result.stdout | is-not-empty) { print -n $result.stdout }
    if ($result.stderr | is-not-empty) { print -e -n $result.stderr }
    if $result.exit_code != 0 {
        error make {msg: $"Compression failed \(exit code: ($result.exit_code)\)"}
    }

    let size = ((^wc -c -- $output | complete).stdout | str trim | str replace -r '\s+.*$' '' | into int)
    let human = if $size > 1048576 {
        $"($size // 1048576)MB"
    } else if $size > 1024 {
        $"($size // 1024)KB"
    } else {
        $"($size)B"
    }
    print $"Created: ($output) \(($human)\)"
}

# ── Archive inspection ──────────────────────────────────────────────────────

# List the contents of an archive without extracting. Returns the listing text.
def archive_list [archive?: any] {
    let archive = ($archive | default "" | into string)
    if ($archive | is-empty) {
        error make {msg: "usage: archive_list <archive>"}
    }
    if (^test -f $archive | complete).exit_code != 0 {
        error make {msg: $"File not found: ($archive)"}
    }
    let name = ($archive | path basename | str lowercase)

    let result = if ($name | str ends-with ".tar.gz") or ($name | str ends-with ".tgz") {
        ^tar -tzf $archive | complete
    } else if ($name | str ends-with ".tar.bz2") or ($name | str ends-with ".tbz") or ($name | str ends-with ".tbz2") {
        ^tar -tjf $archive | complete
    } else if ($name | str ends-with ".tar.xz") or ($name | str ends-with ".txz") {
        ^tar -tJf $archive | complete
    } else if ($name | str ends-with ".tar.zst") or ($name | str ends-with ".tzst") {
        ^tar --zstd -tf $archive | complete
    } else if ($name | str ends-with ".tar") {
        ^tar -tf $archive | complete
    } else if ($name | str ends-with ".zip") or ($name | str ends-with ".jar") or ($name | str ends-with ".war") {
        ^unzip -l $archive | complete
    } else if ($name | str ends-with ".7z") {
        ^7z l $archive | complete
    } else if ($name | str ends-with ".rar") {
        ^unrar l $archive | complete
    } else if ($name | str ends-with ".deb") {
        ^dpkg-deb --contents $archive | complete
    } else if ($name | str ends-with ".rpm") {
        ^rpm -qlp $archive | complete
    } else {
        error make {msg: $"Unknown format: ($archive)"}
    }

    if ($result.stderr | is-not-empty) { print -e -n $result.stderr }
    if $result.exit_code != 0 {
        error make {msg: $"Failed to list archive: ($archive)"}
    }
    $result.stdout
}

# Show archive information (size, format, file count).
def archive_info [archive?: any] {
    let archive = ($archive | default "" | into string)
    if ($archive | is-empty) {
        error make {msg: "usage: archive_info <archive>"}
    }
    if (^test -f $archive | complete).exit_code != 0 {
        error make {msg: $"File not found: ($archive)"}
    }

    let size = ((^wc -c -- $archive | complete).stdout | str trim | str replace -r '\s+.*$' '' | into int)
    let listing = (try { archive_list $archive } catch { "" })
    let file_count = ($listing | lines | length)
    let human = if (which numfmt | is-not-empty) {
        let out = ((^numfmt --to=iec $size | complete).stdout | str trim)
        if ($out | is-empty) { $"($size)B" } else { $out }
    } else {
        $"($size)B"
    }
    let format = ($archive | str replace -r '^.*\.' '')
    let base = ($archive | path basename)

    print ""
    print "  📦 Archive Info"
    print "  ─────────────────────────"
    print $"  File:    ($base)"
    print $"  Size:    ($human)"
    print $"  Files:   ($file_count)"
    print $"  Format:  ($format)"
    print "  ─────────────────────────"
    print ""
}
