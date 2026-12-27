# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-archive.ps1
# @description PowerShell 7 port of the archive helpers
#              (functions/archive.zsh and home/dot_config/fish/functions/*.fish):
#              universal extract/compress, archive listing and archive info.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/archive.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_ARCHIVE_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_ARCHIVE_LOADED = $true

# Resolve an archive tool to its application path (or $null when missing).
function _dotfiles_archive_tool {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name
    )

    Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
}

# Extract any archive format automatically (tar.*, zip, 7z, rar, gz, bz2,
# xz, zst, deb, rpm, iso, dmg).
function extract {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Archive,
        [Parameter(Position = 1)]
        [string]$TargetDir = '.'
    )

    if ([string]::IsNullOrWhiteSpace($Archive)) {
        Write-Error 'usage: extract <archive> [target-dir]'
        return
    }
    if ([string]::IsNullOrWhiteSpace($TargetDir)) { $TargetDir = '.' }
    if (-not (Test-Path -LiteralPath $Archive -PathType Leaf)) {
        Write-Error "File not found: $Archive"
        return
    }
    if (-not (Test-Path -LiteralPath $TargetDir -PathType Container)) {
        New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null
    }

    Write-Output "Extracting: $(Split-Path -Leaf $Archive) → $TargetDir"

    $name = (Split-Path -Leaf $Archive).ToLowerInvariant()
    $exitCode = 0

    switch -Regex ($name) {
        '\.(tar\.gz|tgz)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'extract: tar is required.'; return }
            & $tar.Source -xzf $Archive -C $TargetDir
            $exitCode = $LASTEXITCODE
            break
        }
        '\.(tar\.bz2|tbz|tbz2)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'extract: tar is required.'; return }
            & $tar.Source -xjf $Archive -C $TargetDir
            $exitCode = $LASTEXITCODE
            break
        }
        '\.(tar\.xz|txz)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'extract: tar is required.'; return }
            & $tar.Source -xJf $Archive -C $TargetDir
            $exitCode = $LASTEXITCODE
            break
        }
        '\.(tar\.zst|tzst)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'extract: tar is required.'; return }
            & $tar.Source --zstd -xf $Archive -C $TargetDir
            $exitCode = $LASTEXITCODE
            break
        }
        '\.(tar\.lz|tlz)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'extract: tar is required.'; return }
            & $tar.Source --lzip -xf $Archive -C $TargetDir
            $exitCode = $LASTEXITCODE
            break
        }
        '\.tar\.lz4$' {
            $lz4 = _dotfiles_archive_tool lz4
            $tar = _dotfiles_archive_tool tar
            if (-not $lz4 -or -not $tar) {
                Write-Error 'extract: lz4 and tar are required.'
                return
            }
            $sh = _dotfiles_archive_tool sh
            if (-not $sh) { Write-Error 'extract: sh is required.'; return }
            & $sh.Source -c 'lz4 -dc "$1" | tar -xf - -C "$2"' _ $Archive $TargetDir
            $exitCode = $LASTEXITCODE
            break
        }
        '\.tar\.lzma$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'extract: tar is required.'; return }
            & $tar.Source --lzma -xf $Archive -C $TargetDir
            $exitCode = $LASTEXITCODE
            break
        }
        '\.tar$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'extract: tar is required.'; return }
            & $tar.Source -xf $Archive -C $TargetDir
            $exitCode = $LASTEXITCODE
            break
        }
        '\.gz$' {
            $gunzip = _dotfiles_archive_tool gunzip
            if (-not $gunzip) { Write-Error 'extract: gunzip is required.'; return }
            & $gunzip.Source -k $Archive
            $exitCode = $LASTEXITCODE
            break
        }
        '\.bz2$' {
            $bunzip2 = _dotfiles_archive_tool bunzip2
            if (-not $bunzip2) { Write-Error 'extract: bunzip2 is required.'; return }
            & $bunzip2.Source -k $Archive
            $exitCode = $LASTEXITCODE
            break
        }
        '\.xz$' {
            $unxz = _dotfiles_archive_tool unxz
            if (-not $unxz) { Write-Error 'extract: unxz is required.'; return }
            & $unxz.Source -k $Archive
            $exitCode = $LASTEXITCODE
            break
        }
        '\.zst$' {
            $unzstd = _dotfiles_archive_tool unzstd
            if (-not $unzstd) { Write-Error 'extract: unzstd is required.'; return }
            & $unzstd.Source $Archive
            $exitCode = $LASTEXITCODE
            break
        }
        '\.lz4$' {
            $lz4 = _dotfiles_archive_tool lz4
            if (-not $lz4) { Write-Error 'extract: lz4 is required.'; return }
            & $lz4.Source -d $Archive
            $exitCode = $LASTEXITCODE
            break
        }
        '\.lzma$' {
            $unlzma = _dotfiles_archive_tool unlzma
            if (-not $unlzma) { Write-Error 'extract: unlzma is required.'; return }
            & $unlzma.Source $Archive
            $exitCode = $LASTEXITCODE
            break
        }
        '\.(zip|jar|war)$' {
            $unzip = _dotfiles_archive_tool unzip
            if (-not $unzip) { Write-Error 'extract: unzip is required.'; return }
            & $unzip.Source $Archive -d $TargetDir
            $exitCode = $LASTEXITCODE
            break
        }
        '\.7z$' {
            $sevenZip = _dotfiles_archive_tool 7z
            if (-not $sevenZip) { Write-Error 'extract: 7z is required.'; return }
            & $sevenZip.Source x $Archive "-o$TargetDir"
            $exitCode = $LASTEXITCODE
            break
        }
        '\.rar$' {
            $unrar = _dotfiles_archive_tool unrar
            if (-not $unrar) { Write-Error 'extract: unrar is required.'; return }
            & $unrar.Source x $Archive $TargetDir
            $exitCode = $LASTEXITCODE
            break
        }
        '\.cab$' {
            $cabextract = _dotfiles_archive_tool cabextract
            if (-not $cabextract) { Write-Error 'extract: cabextract is required.'; return }
            & $cabextract.Source -d $TargetDir $Archive
            $exitCode = $LASTEXITCODE
            break
        }
        '\.deb$' {
            $dpkgDeb = _dotfiles_archive_tool dpkg-deb
            if (-not $dpkgDeb) { Write-Error 'extract: dpkg-deb is required.'; return }
            & $dpkgDeb.Source -x $Archive $TargetDir
            $exitCode = $LASTEXITCODE
            break
        }
        '\.rpm$' {
            $rpm2cpio = _dotfiles_archive_tool rpm2cpio
            $cpio = _dotfiles_archive_tool cpio
            if (-not $rpm2cpio -or -not $cpio) {
                Write-Error 'extract: rpm2cpio and cpio are required.'
                return
            }
            $sh = _dotfiles_archive_tool sh
            if (-not $sh) { Write-Error 'extract: sh is required.'; return }
            & $sh.Source -c 'rpm2cpio "$1" | (cd "$2" && cpio -idmv)' _ $Archive $TargetDir
            $exitCode = $LASTEXITCODE
            break
        }
        '\.z$' {
            $uncompress = _dotfiles_archive_tool uncompress
            if (-not $uncompress) { Write-Error 'extract: uncompress is required.'; return }
            & $uncompress.Source $Archive
            $exitCode = $LASTEXITCODE
            break
        }
        '\.iso$' {
            $sevenZip = _dotfiles_archive_tool 7z
            if (-not $sevenZip) { Write-Error 'ISO extraction requires 7z'; return }
            & $sevenZip.Source x $Archive "-o$TargetDir" 2>$null
            $exitCode = $LASTEXITCODE
            break
        }
        '\.dmg$' {
            if ($IsMacOS) {
                $hdiutil = _dotfiles_archive_tool hdiutil
                if (-not $hdiutil) { Write-Error 'extract: hdiutil is required to mount DMG images.'; return }
                & $hdiutil.Source attach $Archive
                $exitCode = $LASTEXITCODE
            } else {
                $sevenZip = _dotfiles_archive_tool 7z
                if (-not $sevenZip) { Write-Error 'extract: 7z is required.'; return }
                & $sevenZip.Source x $Archive "-o$TargetDir" 2>$null
                $exitCode = $LASTEXITCODE
            }
            break
        }
        default {
            Write-Error "Unknown archive format: $Archive"
            return
        }
    }

    if ($exitCode -eq 0) {
        Write-Output "Extracted: $(Split-Path -Leaf $Archive)"
    } else {
        Write-Error "Extraction failed (exit code: $exitCode)"
    }
}

# Create an archive from files/directories. The format follows the output
# filename extension.
function compress {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Output,
        [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
        [string[]]$Sources
    )

    if ([string]::IsNullOrWhiteSpace($Output)) {
        Write-Error 'usage: compress <output-file> <files...>'
        return
    }

    $Sources = @($Sources | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    if ($Sources.Count -eq 0) {
        Write-Error 'No source files specified'
        return
    }

    Write-Output "Creating archive: $Output"

    $name = (Split-Path -Leaf $Output).ToLowerInvariant()
    $exitCode = 0

    switch -Regex ($name) {
        '\.(tar\.gz|tgz)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'compress: tar is required.'; return }
            & $tar.Source -czf $Output @Sources
            $exitCode = $LASTEXITCODE
            break
        }
        '\.(tar\.bz2|tbz)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'compress: tar is required.'; return }
            & $tar.Source -cjf $Output @Sources
            $exitCode = $LASTEXITCODE
            break
        }
        '\.(tar\.xz|txz)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'compress: tar is required.'; return }
            & $tar.Source -cJf $Output @Sources
            $exitCode = $LASTEXITCODE
            break
        }
        '\.(tar\.zst|tzst)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'compress: tar is required.'; return }
            & $tar.Source --zstd -cf $Output @Sources
            $exitCode = $LASTEXITCODE
            break
        }
        '\.tar$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'compress: tar is required.'; return }
            & $tar.Source -cf $Output @Sources
            $exitCode = $LASTEXITCODE
            break
        }
        '\.zip$' {
            $zip = _dotfiles_archive_tool zip
            if (-not $zip) { Write-Error 'compress: zip is required.'; return }
            & $zip.Source -r $Output @Sources
            $exitCode = $LASTEXITCODE
            break
        }
        '\.7z$' {
            $sevenZip = _dotfiles_archive_tool 7z
            if (-not $sevenZip) { Write-Error 'compress: 7z is required.'; return }
            & $sevenZip.Source a $Output @Sources
            $exitCode = $LASTEXITCODE
            break
        }
        '\.gz$' {
            if ($Sources.Count -eq 1 -and (Test-Path -LiteralPath $Sources[0] -PathType Leaf)) {
                $gzip = _dotfiles_archive_tool gzip
                if (-not $gzip) { Write-Error 'compress: gzip is required.'; return }
                & $gzip.Source -k $Sources[0]
                if ($LASTEXITCODE -eq 0) {
                    Move-Item -LiteralPath "$($Sources[0]).gz" -Destination $Output -Force
                }
                $exitCode = $LASTEXITCODE
            } else {
                Write-Error 'gz format supports only a single file'
                return
            }
            break
        }
        '\.bz2$' {
            if ($Sources.Count -eq 1 -and (Test-Path -LiteralPath $Sources[0] -PathType Leaf)) {
                $bzip2 = _dotfiles_archive_tool bzip2
                if (-not $bzip2) { Write-Error 'compress: bzip2 is required.'; return }
                & $bzip2.Source -k $Sources[0]
                if ($LASTEXITCODE -eq 0) {
                    Move-Item -LiteralPath "$($Sources[0]).bz2" -Destination $Output -Force
                }
                $exitCode = $LASTEXITCODE
            } else {
                Write-Error 'bz2 format supports only a single file'
                return
            }
            break
        }
        '\.xz$' {
            if ($Sources.Count -eq 1 -and (Test-Path -LiteralPath $Sources[0] -PathType Leaf)) {
                $xz = _dotfiles_archive_tool xz
                if (-not $xz) { Write-Error 'compress: xz is required.'; return }
                & $xz.Source -k $Sources[0]
                if ($LASTEXITCODE -eq 0) {
                    Move-Item -LiteralPath "$($Sources[0]).xz" -Destination $Output -Force
                }
                $exitCode = $LASTEXITCODE
            } else {
                Write-Error 'xz format supports only a single file'
                return
            }
            break
        }
        '\.zst$' {
            if ($Sources.Count -eq 1 -and (Test-Path -LiteralPath $Sources[0] -PathType Leaf)) {
                $zstd = _dotfiles_archive_tool zstd
                if (-not $zstd) { Write-Error 'compress: zstd is required.'; return }
                & $zstd.Source $Sources[0] -o $Output
                $exitCode = $LASTEXITCODE
            } else {
                Write-Error 'zst format supports only a single file'
                return
            }
            break
        }
        default {
            Write-Error "Unknown archive format: $Output"
            return
        }
    }

    if ($exitCode -eq 0) {
        $size = 0
        try { $size = (Get-Item -LiteralPath $Output -ErrorAction Stop).Length } catch { $size = 0 }
        if ($size -gt 1048576) {
            $human = "$([long]($size / 1048576))MB"
        } elseif ($size -gt 1024) {
            $human = "$([long]($size / 1024))KB"
        } else {
            $human = "${size}B"
        }
        Write-Output "Created: $Output ($human)"
    } else {
        Write-Error "Compression failed (exit code: $exitCode)"
    }
}

# List the contents of an archive without extracting it.
function archive_list {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Archive
    )

    if ([string]::IsNullOrWhiteSpace($Archive)) {
        Write-Error 'usage: archive_list <archive>'
        return
    }
    if (-not (Test-Path -LiteralPath $Archive -PathType Leaf)) {
        Write-Error "File not found: $Archive"
        return
    }

    $name = (Split-Path -Leaf $Archive).ToLowerInvariant()

    switch -Regex ($name) {
        '\.(tar\.gz|tgz)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'archive_list: tar is required.'; return }
            & $tar.Source -tzf $Archive
            break
        }
        '\.(tar\.bz2|tbz|tbz2)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'archive_list: tar is required.'; return }
            & $tar.Source -tjf $Archive
            break
        }
        '\.(tar\.xz|txz)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'archive_list: tar is required.'; return }
            & $tar.Source -tJf $Archive
            break
        }
        '\.(tar\.zst|tzst)$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'archive_list: tar is required.'; return }
            & $tar.Source --zstd -tf $Archive
            break
        }
        '\.tar$' {
            $tar = _dotfiles_archive_tool tar
            if (-not $tar) { Write-Error 'archive_list: tar is required.'; return }
            & $tar.Source -tf $Archive
            break
        }
        '\.(zip|jar|war)$' {
            $unzip = _dotfiles_archive_tool unzip
            if (-not $unzip) { Write-Error 'archive_list: unzip is required.'; return }
            & $unzip.Source -l $Archive
            break
        }
        '\.7z$' {
            $sevenZip = _dotfiles_archive_tool 7z
            if (-not $sevenZip) { Write-Error 'archive_list: 7z is required.'; return }
            & $sevenZip.Source l $Archive
            break
        }
        '\.rar$' {
            $unrar = _dotfiles_archive_tool unrar
            if (-not $unrar) { Write-Error 'archive_list: unrar is required.'; return }
            & $unrar.Source l $Archive
            break
        }
        '\.deb$' {
            $dpkgDeb = _dotfiles_archive_tool dpkg-deb
            if (-not $dpkgDeb) { Write-Error 'archive_list: dpkg-deb is required.'; return }
            & $dpkgDeb.Source --contents $Archive
            break
        }
        '\.rpm$' {
            $rpm = _dotfiles_archive_tool rpm
            if (-not $rpm) { Write-Error 'archive_list: rpm is required.'; return }
            & $rpm.Source -qlp $Archive
            break
        }
        default {
            Write-Error "Unknown format: $Archive"
            return
        }
    }
}

# Show archive information (size, format, file count).
function archive_info {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Archive
    )

    if ([string]::IsNullOrWhiteSpace($Archive)) {
        Write-Error 'usage: archive_info <archive>'
        return
    }
    if (-not (Test-Path -LiteralPath $Archive -PathType Leaf)) {
        Write-Error "File not found: $Archive"
        return
    }

    $size = (Get-Item -LiteralPath $Archive).Length
    $listing = @(archive_list $Archive 2>$null)
    $fileCount = $listing.Count

    $numfmt = Get-Command numfmt -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $human = $null
    if ($numfmt) { $human = (& $numfmt.Source --to=iec $size 2>$null | Select-Object -First 1) }
    if ([string]::IsNullOrWhiteSpace($human)) { $human = "${size}B" }

    $leaf = Split-Path -Leaf $Archive
    if ($leaf.Contains('.')) {
        $format = $leaf.Substring($leaf.LastIndexOf('.') + 1)
    } else {
        $format = $leaf
    }

    Write-Output ''
    Write-Output '  📦 Archive Info'
    Write-Output '  ─────────────────────────'
    Write-Output "  File:    $leaf"
    Write-Output "  Size:    $human"
    Write-Output "  Files:   $fileCount"
    Write-Output "  Format:  $format"
    Write-Output '  ─────────────────────────'
    Write-Output ''
}
