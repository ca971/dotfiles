# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-fileops.ps1
# @description PowerShell 7 port of the file-operation helpers
#              (functions/file-ops.zsh and home/dot_config/fish/functions/*.fish):
#              backups, swaps, secure delete, bulk renames, file info, diffs
#              and scratch files.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/file-ops.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_FILEOPS_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_FILEOPS_LOADED = $true

# ── Backup & restore ────────────────────────────────────────────────────────

# Create a timestamped backup of a file or directory.
function backup {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Path
    )

    if ([string]::IsNullOrWhiteSpace($Path)) {
        Write-Error 'usage: backup <file-or-dir>'
        return
    }
    if (-not (Test-Path -LiteralPath $Path)) {
        Write-Error "Not found: $Path"
        return
    }

    $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $backupPath = "$Path.bak.$timestamp"

    Copy-Item -LiteralPath $Path -Destination $backupPath -Recurse -Force
    Write-Output "Backup created: $backupPath"
}

# Swap the names of two files.
function swap {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$FileA,
        [Parameter(Position = 1)]
        [string]$FileB
    )

    if ([string]::IsNullOrWhiteSpace($FileA) -or [string]::IsNullOrWhiteSpace($FileB)) {
        Write-Error 'usage: swap <file1> <file2>'
        return
    }
    if (-not (Test-Path -LiteralPath $FileA) -or -not (Test-Path -LiteralPath $FileB)) {
        Write-Error 'Both files must exist'
        return
    }

    $fullA = (Get-Item -LiteralPath $FileA -Force).FullName
    $fullB = (Get-Item -LiteralPath $FileB -Force).FullName
    $temp = Join-Path (Split-Path -Parent $fullA) (
        '.' + (Split-Path -Leaf $fullA) + '.swap.' + [System.IO.Path]::GetRandomFileName())

    Move-Item -LiteralPath $fullA -Destination $temp
    try {
        Move-Item -LiteralPath $fullB -Destination $fullA -ErrorAction Stop
        Move-Item -LiteralPath $temp -Destination $fullB -ErrorAction Stop
    } catch {
        Write-Error "swap failed: $($_.Exception.Message)"
        return
    }

    Write-Output "Swapped: $FileA ↔ $FileB"
}

# ── Secure operations ───────────────────────────────────────────────────────

# Securely delete a file by overwriting it with random data first.
function secure_delete {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Path
    )

    if ([string]::IsNullOrWhiteSpace($Path)) {
        Write-Error 'usage: secure_delete <file>'
        return
    }

    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if (-not $item -or $item.PSIsContainer) {
        Write-Error "File not found: $Path"
        return
    }

    if (-not (confirm "Securely delete $Path? (UNRECOVERABLE)")) {
        return
    }

    $shred = Get-Command shred -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($shred) {
        & $shred.Source -vfz -n 3 -- $item.FullName
        if ($LASTEXITCODE -ne 0) {
            Write-Error "secure_delete: shred failed for $Path"
            return
        }
    } else {
        # Fallback: overwrite the file in place with random bytes.
        $length = $item.Length
        if ($length -gt 0) {
            $stream = [System.IO.File]::Open($item.FullName, [System.IO.FileMode]::Open,
                [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
            try {
                $buffer = [byte[]]::new(65536)
                $remaining = [long]$length
                while ($remaining -gt 0) {
                    [System.Security.Cryptography.RandomNumberGenerator]::Fill($buffer)
                    $chunk = [int][Math]::Min([long]$buffer.Length, $remaining)
                    $stream.Write($buffer, 0, $chunk)
                    $remaining -= $chunk
                }
                $stream.Flush()
            } finally {
                $stream.Dispose()
            }
        }
    }

    Remove-Item -LiteralPath $item.FullName -Force -ErrorAction SilentlyContinue
    Write-Output "Securely deleted: $Path"
}

# ── Bulk operations ─────────────────────────────────────────────────────────

# Bulk rename files in one directory by replacing a substring of their names.
function bulk_rename {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Search,
        [Parameter(Position = 1)]
        [string]$Replace,
        [Parameter(Position = 2)]
        [string]$Directory = '.'
    )

    if ([string]::IsNullOrWhiteSpace($Search) -or [string]::IsNullOrWhiteSpace($Replace)) {
        Write-Error 'usage: bulk_rename <search> <replace> [dir]'
        return
    }
    if ([string]::IsNullOrWhiteSpace($Directory)) { $Directory = '.' }

    $files = @(Get-ChildItem -LiteralPath $Directory -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notlike '.*' -and $_.Name -like "*$Search*" })

    if ($files.Count -eq 0) {
        Write-Output "No files matching: *$Search*"
        return
    }

    Write-Output '  Files to rename:'
    foreach ($file in $files) {
        $newName = $file.Name.Replace($Search, $Replace)
        Write-Output ("    {0} → {1}" -f $file.Name, $newName)
    }

    if (-not (confirm 'Apply rename?')) { return }

    foreach ($file in $files) {
        $newName = $file.Name.Replace($Search, $Replace)
        Move-Item -LiteralPath $file.FullName -Destination (Join-Path $file.DirectoryName $newName) -Force
    }
    Write-Output 'Rename complete'
}

# Change file extensions in bulk in one directory.
function change_ext {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$OldExt,
        [Parameter(Position = 1)]
        [string]$NewExt,
        [Parameter(Position = 2)]
        [string]$Directory = '.'
    )

    if ([string]::IsNullOrWhiteSpace($OldExt) -or [string]::IsNullOrWhiteSpace($NewExt)) {
        Write-Error 'usage: change_ext <old_ext> <new_ext> [dir]'
        return
    }
    if ([string]::IsNullOrWhiteSpace($Directory)) { $Directory = '.' }

    $suffix = ".$OldExt"
    $files = @(Get-ChildItem -LiteralPath $Directory -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notlike '.*' -and $_.Name.EndsWith($suffix, [System.StringComparison]::Ordinal) })

    $count = 0
    foreach ($file in $files) {
        $base = $file.Name.Substring(0, $file.Name.Length - $suffix.Length)
        $newName = "$base.$NewExt"
        Move-Item -LiteralPath $file.FullName -Destination (Join-Path $file.DirectoryName $newName) -Force
        $count++
    }

    Write-Output "Renamed $count files: .$OldExt → .$NewExt"
}

# ── File information ────────────────────────────────────────────────────────

# Show detailed information about a file (type, size, permissions, etc.).
function fileinfo {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Path
    )

    if ([string]::IsNullOrWhiteSpace($Path)) {
        Write-Error 'usage: fileinfo <file>'
        return
    }

    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if (-not $item) {
        Write-Error "Not found: $Path"
        return
    }

    $fileCommand = Get-Command file -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1

    Write-Output ''
    Write-Output "  📄 File Info: $Path"
    Write-Output '  ─────────────────────────────────'

    if ($fileCommand) {
        $type = (& $fileCommand.Source -b -- $Path 2>$null | Select-Object -First 1)
        $mime = (& $fileCommand.Source -b --mime-type -- $Path 2>$null | Select-Object -First 1)
    } else {
        $type = if ($item.PSIsContainer) { 'directory' } else { 'file' }
        $mime = ''
    }
    Write-Output "  Type:      $type"
    Write-Output "  MIME:      $mime"

    if (-not $item.PSIsContainer) {
        $size = $item.Length
        $numfmt = Get-Command numfmt -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        $human = $null
        if ($numfmt) { $human = (& $numfmt.Source --to=iec $size 2>$null | Select-Object -First 1) }
        if ([string]::IsNullOrWhiteSpace($human)) { $human = "${size}B" }
        Write-Output "  Size:      $human ($size bytes)"

        $text = ''
        try { $text = [System.IO.File]::ReadAllText($item.FullName) } catch { }
        $lineCount = ([regex]::Matches($text, "`n")).Count
        $wordCount = ([regex]::Matches($text, '\S+')).Count
        Write-Output "  Lines:     $lineCount"
        Write-Output "  Words:     $wordCount"

        if ($fileCommand) {
            $encoding = (& $fileCommand.Source -b --mime-encoding -- $Path 2>$null | Select-Object -First 1)
        } else {
            $encoding = ''
        }
        Write-Output "  Encoding:  $encoding"
    }

    $octal = $null
    $unixStatProperty = $item.PSObject.Properties['UnixStat']
    if ($unixStatProperty -and $unixStatProperty.Value) {
        $octal = [Convert]::ToString(([int]$unixStatProperty.Value.Mode -band 4095), 8)
    }
    if ($octal) {
        Write-Output "  Perms:     $($item.UnixMode) ($octal)"
    } else {
        Write-Output "  Perms:     $($item.UnixMode)"
    }
    Write-Output "  Owner:     $($item.User):$($item.Group)"
    Write-Output "  Modified:  $($item.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))"

    if ($item.LinkType) {
        $target = $item.LinkTarget
        try {
            $resolved = $item.ResolveLinkTarget($true)
            if ($resolved) { $target = $resolved.FullName }
        } catch { }
        Write-Output "  Symlink→:  $target"
    }

    Write-Output '  ─────────────────────────────────'
    Write-Output ''
}

# Compare two files with delta, bat or diff.
function compare {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$FileA,
        [Parameter(Position = 1)]
        [string]$FileB
    )

    if ([string]::IsNullOrWhiteSpace($FileA) -or [string]::IsNullOrWhiteSpace($FileB)) {
        Write-Error 'usage: compare <file1> <file2>'
        return
    }

    $delta = Get-Command delta -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($delta) {
        & $delta.Source $FileA $FileB
        return
    }

    $diff = Get-Command diff -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $diff) {
        Write-Error 'compare: diff is required.'
        return
    }

    $bat = Get-Command bat -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($bat) {
        & $diff.Source -u $FileA $FileB 2>$null | & $bat.Source --language diff
    } else {
        & $diff.Source -u --color $FileA $FileB
    }
}

# ── Quick file creation ─────────────────────────────────────────────────────

# Create a file with content from the arguments (parents are created too).
function mkfile {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Path,
        [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
        [string[]]$Content
    )

    if ([string]::IsNullOrWhiteSpace($Path)) {
        Write-Error 'usage: mkfile <file> [content]'
        return
    }

    $text = ''
    if ($Content -and $Content.Count -gt 0) { $text = $Content -join ' ' }

    $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    $parent = [System.IO.Path]::GetDirectoryName($full)
    if ($parent) { [System.IO.Directory]::CreateDirectory($parent) | Out-Null }

    if ($text -ne '') {
        [System.IO.File]::WriteAllText($full, $text + "`n")
    } elseif ([System.IO.File]::Exists($full)) {
        [System.IO.File]::SetLastWriteTime($full, [DateTime]::Now)
    } else {
        [System.IO.File]::WriteAllText($full, '')
    }

    Write-Output "Created: $Path"
}

# Create a temporary file, open it in $EDITOR (default nvim) and print its path.
function tmpfile {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Extension = 'txt'
    )

    if ([string]::IsNullOrWhiteSpace($Extension)) { $Extension = 'txt' }

    $random = [System.IO.Path]::GetRandomFileName().Substring(0, 6)
    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) "scratch-$random.$Extension"
    [System.IO.File]::WriteAllText($tmp, '')

    $editor = if ([string]::IsNullOrWhiteSpace($env:EDITOR)) { 'nvim' } else { $env:EDITOR }
    if (-not (Get-Command $editor -ErrorAction SilentlyContinue)) {
        Write-Error "tmpfile: editor not found: $editor"
        return
    }

    & $editor $tmp
    Write-Output $tmp
}
