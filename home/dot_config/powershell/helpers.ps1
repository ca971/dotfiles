# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers.ps1
# @description PowerShell 7 adaptation of the zsh helper library
#              (functions/_helpers.zsh) and its fish port: string, clipboard,
#              path, date, encoding and miscellaneous interactive helpers.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/_helpers.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_LOADED = $true

# NOTE: `uuid` is defined in complex-aliases.ps1 because it is an alias in
# definitions/aliases.toml. `genuuid` below is the zsh helper name for it.

# ── Confirmation prompts ────────────────────────────────────────────────────

# Ask a yes/no question; returns $true when confirmed (empty answer = default).
function confirm {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Message = 'Are you sure?',
        [Parameter(Position = 1)]
        [string]$Default = 'n'
    )

    $defaultLower = if ([string]::IsNullOrWhiteSpace($Default)) { 'n' } else { $Default.ToLowerInvariant() }
    $hint = if ($defaultLower -eq 'y') { '[Y/n]' } else { '[y/N]' }
    $answer = ([string](Read-Host "$Message $hint")).Trim().ToLowerInvariant()

    if ($answer -eq '') { return ($defaultLower -eq 'y') }
    return ($answer -eq 'y')
}

# Ask the user to pick one option; prints the selected option string.
function choose {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Prompt,
        [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
        [string[]]$Options
    )

    if (-not $Options -or $Options.Count -eq 0) {
        Write-Error 'usage: choose <prompt> <option> [...]'
        return
    }

    Write-Host ''
    Write-Host "  $Prompt"
    Write-Host ''
    for ($i = 0; $i -lt $Options.Count; $i++) {
        Write-Host ("  {0}) {1}" -f ($i + 1), $Options[$i])
    }
    Write-Host ''

    $answer = Read-Host ("  Choice [1-{0}]" -f $Options.Count)
    if ($answer -match '^\d+$') {
        $index = [int]$answer - 1
        if ($index -ge 0 -and $index -lt $Options.Count) {
            return $Options[$index]
        }
    }
}

# ── String utilities ────────────────────────────────────────────────────────

function lowercase {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [AllowEmptyString()]
        [string]$Text = ''
    )
    process { $Text.ToLowerInvariant() }
}

function uppercase {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [AllowEmptyString()]
        [string]$Text = ''
    )
    process { $Text.ToUpperInvariant() }
}

function trim {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [AllowEmptyString()]
        [string]$Text = ''
    )
    process { $Text.Trim() }
}

# Number of Unicode code points (not UTF-16 code units).
function strlen {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [AllowEmptyString()]
        [string]$Text = ''
    )
    process { @($Text.EnumerateRunes()).Count }
}

function repeat_str {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [AllowEmptyString()]
        [string]$Text = '',
        [Parameter(Position = 1)]
        [int]$Count = 1
    )
    process {
        if ($Count -gt 0 -and $Text -ne '') { $Text * $Count }
    }
}

# Print a separator line; defaults to the console width (or 80).
function separator {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Character = '─',
        [Parameter(Position = 1)]
        [int]$Width = 0
    )

    if ([string]::IsNullOrEmpty($Character)) { $Character = '─' }
    if ($Width -le 0) {
        $Width = 80
        try {
            if ([Console]::WindowWidth -gt 0) { $Width = [Console]::WindowWidth }
        } catch { }
    }

    repeat_str -Text $Character -Count $Width
}

# ── Clipboard operations ────────────────────────────────────────────────────

# Copy text to the system clipboard (argument, pipeline input or stdin).
function clip {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [AllowEmptyString()]
        [string]$Text
    )

    begin { $parts = [System.Collections.Generic.List[string]]::new() }
    process {
        if ($PSBoundParameters.ContainsKey('Text')) { $parts.Add([string]$Text) }
    }
    end {
        $value = if ($parts.Count -gt 0) { $parts -join [Environment]::NewLine } else { [Console]::In.ReadToEnd() }

        if (Get-Command Set-Clipboard -ErrorAction SilentlyContinue) {
            try { Set-Clipboard -Value $value; return } catch { }
        }
        if ($IsMacOS) { $value | & pbcopy; return }
        if ($IsWindows) { $value | & clip.exe; return }
        if ($IsLinux -and (Test-Path -LiteralPath '/proc/version') -and
            (Get-Content -Raw -LiteralPath '/proc/version') -match 'microsoft|wsl' -and
            (Get-Command clip.exe -ErrorAction SilentlyContinue)) {
            $value | & clip.exe
            return
        }
        if (Get-Command wl-copy -ErrorAction SilentlyContinue) { $value | & wl-copy; return }
        if (Get-Command xclip -ErrorAction SilentlyContinue) { $value | & xclip -selection clipboard; return }
        if (Get-Command xsel -ErrorAction SilentlyContinue) { $value | & xsel --clipboard --input; return }

        Write-Error 'No clipboard tool found (install wl-clipboard, xclip, or xsel).'
    }
}

# Read the system clipboard as text.
function paste_clip {
    [CmdletBinding()]
    param()

    if (Get-Command Get-Clipboard -ErrorAction SilentlyContinue) {
        try { return Get-Clipboard -Raw } catch { }
    }
    if ($IsMacOS) { return ((& pbpaste) -join [Environment]::NewLine) }
    if ($IsWindows) { return ((& powershell.exe -NoProfile -Command Get-Clipboard) -join [Environment]::NewLine) }
    if ($IsLinux -and (Test-Path -LiteralPath '/proc/version') -and
        (Get-Content -Raw -LiteralPath '/proc/version') -match 'microsoft|wsl' -and
        (Get-Command powershell.exe -ErrorAction SilentlyContinue)) {
        $out = & powershell.exe -NoProfile -Command Get-Clipboard
        return (($out -join "`n") -replace "`r", '')
    }
    if (Get-Command wl-paste -ErrorAction SilentlyContinue) { return ((& wl-paste) -join [Environment]::NewLine) }
    if (Get-Command xclip -ErrorAction SilentlyContinue) { return ((& xclip -selection clipboard -o) -join [Environment]::NewLine) }
    if (Get-Command xsel -ErrorAction SilentlyContinue) { return ((& xsel --clipboard --output) -join [Environment]::NewLine) }

    Write-Error 'No clipboard tool found (install wl-clipboard, xclip, or xsel).'
}

# Copy the current working directory to the clipboard.
function cpwd {
    $path = (Get-Location).Path
    clip $path
    Write-Host "Copied to clipboard: $path"
}

# Copy a file's content to the clipboard.
function cpfile {
    param(
        [Parameter(Position = 0)]
        [string]$Path
    )

    if ([string]::IsNullOrWhiteSpace($Path)) { Write-Error 'usage: cpfile <file>'; return }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { Write-Error "File not found: $Path"; return }

    clip ([string](Get-Content -Raw -LiteralPath $Path))
    Write-Host "File content copied: $Path"
}

# ── Path utilities ──────────────────────────────────────────────────────────

# Absolute/real path with safe fallbacks; resolves symlinks when possible.
function realpath_safe {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [string]$Path
    )

    process {
        if ([string]::IsNullOrWhiteSpace($Path)) { return }

        try {
            $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
        } catch {
            return $Path
        }

        if (Test-Path -LiteralPath $full) {
            $realpath = Get-Command realpath -CommandType Application -ErrorAction SilentlyContinue |
                Select-Object -First 1
            if ($realpath) {
                $realpathPath = $realpath.Source
                $resolved = & $realpathPath -- $full 2>$null
                if ($LASTEXITCODE -eq 0 -and $resolved) { return [string]($resolved | Select-Object -First 1) }
            }

            $item = Get-Item -LiteralPath $full -Force -ErrorAction SilentlyContinue
            if ($item) {
                try {
                    $target = $item.ResolveLinkTarget($true)
                    if ($target) { return $target.FullName }
                } catch { }
                return $item.FullName
            }
        }

        return $full
    }
}

# True when the path (default: current directory) is inside a Git work tree.
function is_git_repo {
    param([Parameter(Position = 0)][string]$Path = '.')

    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return $false }
    $inside = & git -C $Path rev-parse --is-inside-work-tree 2>$null
    return ($LASTEXITCODE -eq 0 -and "$inside" -eq 'true')
}

# Print the root of the current Git repository.
function git_root {
    param([Parameter(Position = 0)][string]$Path = '.')

    $root = & git -C $Path rev-parse --show-toplevel 2>$null
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace("$root")) {
        Write-Error 'Not inside a Git repository'
        return
    }
    return [string]$root
}

# ── Date / time utilities ───────────────────────────────────────────────────

function now_iso { [DateTimeOffset]::Now.ToString('yyyy-MM-ddTHH:mm:sszzz') }

function now_unix { [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() }

function from_unix {
    param([Parameter(Position = 0)][long]$Timestamp)

    if (-not $PSBoundParameters.ContainsKey('Timestamp')) {
        Write-Error 'usage: from_unix <timestamp>'
        return
    }
    $date = [DateTimeOffset]::FromUnixTimeSeconds($Timestamp).LocalDateTime
    return $date.ToString('yyyy-MM-dd HH:mm:ss', [System.Globalization.CultureInfo]::InvariantCulture)
}

function time_ago {
    param([Parameter(Position = 0)][long]$Timestamp)

    if (-not $PSBoundParameters.ContainsKey('Timestamp')) {
        Write-Error 'usage: time_ago <timestamp>'
        return
    }

    $diff = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - $Timestamp
    if ($diff -lt 60) { return ('{0}s ago' -f $diff) }
    if ($diff -lt 3600) { return ('{0}m ago' -f [long]($diff / 60)) }
    if ($diff -lt 86400) { return ('{0}h ago' -f [long]($diff / 3600)) }
    if ($diff -lt 604800) { return ('{0}d ago' -f [long]($diff / 86400)) }
    return ('{0}w ago' -f [long]($diff / 604800))
}

# ── Encoding utilities ──────────────────────────────────────────────────────

function urlencode {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [AllowEmptyString()]
        [string]$Text = ''
    )
    process {
        # Like Python's urllib.parse.quote default: '/' is left unescaped.
        [Uri]::EscapeDataString($Text).Replace('%2F', '/')
    }
}

function urldecode {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [AllowEmptyString()]
        [string]$Text = ''
    )
    process { [Uri]::UnescapeDataString($Text) }
}

# Base64-encode text (argument or pipeline), or a file with -File/-f.
function b64encode {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [AllowEmptyString()]
        [string]$Text = '',
        [switch]$File
    )

    begin { $parts = [System.Collections.Generic.List[string]]::new() }
    process { $parts.Add($Text) }
    end {
        if ($File) {
            $path = if ($parts.Count -gt 0) { $parts[0] } else { '' }
            if ([string]::IsNullOrWhiteSpace($path)) { Write-Error 'usage: b64encode -f <file>'; return }
            if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { Write-Error "File not found: $path"; return }
            $bytes = [System.IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $path).ProviderPath)
        } else {
            $bytes = [System.Text.Encoding]::UTF8.GetBytes(($parts -join "`n"))
        }
        [System.Convert]::ToBase64String($bytes)
    }
}

# Base64-decode text (argument or pipeline).
function b64decode {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [AllowEmptyString()]
        [string]$Text = ''
    )

    begin { $parts = [System.Collections.Generic.List[string]]::new() }
    process { $parts.Add($Text) }
    end {
        $value = ($parts -join "`n") -replace '\s', ''
        if ($value -eq '') { return }
        [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($value))
    }
}

# Pretty-print JSON from an argument, a file path or the pipeline.
function jsonpp {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [AllowNull()]
        [AllowEmptyString()]
        [string]$Json
    )

    begin { $parts = [System.Collections.Generic.List[string]]::new() }
    process { if ($PSBoundParameters.ContainsKey('Json')) { $parts.Add([string]$Json) } }
    end {
        $text = $parts -join "`n"
        if ([string]::IsNullOrWhiteSpace($text)) { Write-Error 'usage: jsonpp <json|file>'; return }
        if (Test-Path -LiteralPath $text -PathType Leaf -ErrorAction SilentlyContinue) {
            $text = Get-Content -Raw -LiteralPath $text
        }
        $parsed = $text | ConvertFrom-Json -Depth 100
        ConvertTo-Json -InputObject $parsed -Depth 100
    }
}

# ── Miscellaneous ───────────────────────────────────────────────────────────

# Random alphanumeric password (default 24, minimum 8), crypto RNG.
function genpass {
    param([Parameter(Position = 0)][int]$Length = 24)

    if ($Length -lt 8) { Write-Error 'usage: genpass [length >= 8]'; return }

    $alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'
    $builder = [System.Text.StringBuilder]::new($Length)
    for ($i = 0; $i -lt $Length; $i++) {
        [void]$builder.Append($alphabet[[System.Security.Cryptography.RandomNumberGenerator]::GetInt32($alphabet.Length)])
    }
    $builder.ToString()
}

# Alias of uuid (zsh helper name).
function genuuid { uuid }

# Count down N seconds, then print a message.
function countdown {
    param(
        [Parameter(Position = 0)][int]$Seconds,
        [Parameter(Position = 1)][string]$Message = "Time's up!"
    )

    if (-not $PSBoundParameters.ContainsKey('Seconds') -or $Seconds -lt 0) {
        Write-Error 'usage: countdown <seconds> [message]'
        return
    }

    for ($remaining = $Seconds; $remaining -gt 0; $remaining--) {
        Write-Host -NoNewline ("`r  ⏱  {0:00}:{1:00} " -f [math]::Floor($remaining / 60), ($remaining % 60))
        Start-Sleep -Seconds 1
    }
    Write-Host ("`r  🔔 $Message")
}

# Serve the current directory over HTTP with python3 (default port 8000).
# Usage: serve [port] [python http.server options...]
function serve {
    $port = 8000
    $serverArgs = @($args)
    if ($serverArgs.Count -gt 0 -and $serverArgs[0] -match '^\d+$') {
        $port = [int]$serverArgs[0]
        $serverArgs = @($serverArgs | Select-Object -Skip 1)
    }

    if (-not (Get-Command python3 -ErrorAction SilentlyContinue)) {
        Write-Error 'serve: python3 is required.'
        return
    }

    $bind = '127.0.0.1'
    $hasBind = $false
    for ($i = 0; $i -lt $serverArgs.Count; $i++) {
        if ($serverArgs[$i] -eq '--bind') {
            $hasBind = $true
            if ($i + 1 -lt $serverArgs.Count) { $bind = $serverArgs[$i + 1] }
        } elseif ($serverArgs[$i] -like '--bind=*') {
            $hasBind = $true
            $bind = $serverArgs[$i].Substring(7)
        }
    }
    if (-not $hasBind) { $serverArgs = @('--bind', $bind) + $serverArgs }

    Write-Host "Serving $((Get-Location).Path) on http://${bind}:$port"
    python3 -m http.server $port @serverArgs
}
