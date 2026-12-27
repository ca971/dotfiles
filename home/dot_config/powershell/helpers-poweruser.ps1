# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-poweruser.ps1
# @description PowerShell 7 port of the power-user helpers
#              (home/dot_config/fish/functions/*.fish, functions/_helpers.zsh
#              and functions/network.zsh): directories, timer/notifications,
#              trash, HTTP status lookup, NATO spelling, WIP commits, merged
#              branch cleanup, listening ports, public IP and secure clipboard.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         home/dot_config/fish/functions/, functions/_helpers.zsh,
#              functions/network.zsh
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_POWERUSER_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_POWERUSER_LOADED = $true

# ── Directories ─────────────────────────────────────────────────────────────

# Create a directory (and its parents) and cd into it.
function mkcd {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Path,
        [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
        [string[]]$Rest
    )

    if (-not $PSBoundParameters.ContainsKey('Path') -or $Rest.Count -gt 0 -or
        [string]::IsNullOrWhiteSpace($Path)) {
        Write-Error 'usage: mkcd <dir>'
        return
    }

    try {
        $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
        [void][System.IO.Directory]::CreateDirectory($full)
        Set-Location -LiteralPath $full -ErrorAction Stop
    } catch {
        Write-Error "mkcd: $($_.Exception.Message)"
    }
}

# Create a temporary directory and cd into it; print the directory path.
function tempd {
    [CmdletBinding()]
    param()

    $base = [System.IO.Path]::GetTempPath()
    if ([string]::IsNullOrWhiteSpace($base)) { $base = '/tmp' }

    do {
        $name = 'tempd.' + [System.Guid]::NewGuid().ToString('N').Substring(0, 6)
        $dir = Join-Path $base $name
    } while (Test-Path -LiteralPath $dir)

    try {
        [void][System.IO.Directory]::CreateDirectory($dir)
        Set-Location -LiteralPath $dir -ErrorAction Stop
    } catch {
        Write-Error "tempd: $($_.Exception.Message)"
        return
    }
    Write-Output $dir
}

# ── Timer and notifications ─────────────────────────────────────────────────

# Countdown then notify: timer 5s | 10m | 1h | 90 [message]
function timer {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Duration,
        [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
        [string[]]$Message
    )

    if (-not $PSBoundParameters.ContainsKey('Duration')) {
        Write-Error 'usage: timer <duration> [message]   e.g. 5s, 10m, 1h, 90'
        return
    }

    $spec = if ($null -eq $Duration) { '' } else { $Duration.ToLowerInvariant() }
    $seconds = [double]0
    if ($spec -match '^[0-9]+$') {
        $seconds = [double]$spec
    } elseif ($spec -match '^(?:([0-9]+)h)?(?:([0-9]+)m)?(?:([0-9]+)s)?$') {
        $hours = $Matches[1]
        $minutes = $Matches[2]
        $secs = $Matches[3]
        if ($hours) { $seconds += [double]$hours * 3600 }
        if ($minutes) { $seconds += [double]$minutes * 60 }
        if ($secs) { $seconds += [double]$secs }
    }
    if ($seconds -le 0) {
        Write-Error "timer: invalid duration: $Duration"
        return
    }

    $text = if ($Message -and $Message.Count -gt 0) { $Message -join ' ' } else { '' }
    if ([string]::IsNullOrEmpty($text)) { $text = 'timer done' }

    Write-Output "timer: $seconds s — $text"
    Start-Sleep -Seconds $seconds
    notify $text
}

# Show a desktop notification (macOS osascript, notify-send), else print it.
function notify {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
        [string[]]$Message
    )

    $text = if ($Message -and $Message.Count -gt 0) { $Message -join ' ' } else { '' }
    if ([string]::IsNullOrEmpty($text)) { $text = 'notification' }

    if ($IsMacOS) {
        $osascript = Get-Command osascript -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($osascript) {
            & $osascript.Source -e 'on run argv' `
                -e 'display notification (item 1 of argv) with title "PowerShell"' `
                -e 'end run' -- $text 2>$null | Out-Null
            return
        }
    }

    $notifySend = Get-Command notify-send -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($notifySend) {
        & $notifySend.Source 'PowerShell' $text 2>$null | Out-Null
        return
    }

    Write-Output $text
}

# ── Trash ───────────────────────────────────────────────────────────────────

# Move files to the Trash instead of deleting them.
function trash {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
        [string[]]$Path
    )

    if (-not $Path -or $Path.Count -eq 0) {
        Write-Error 'usage: trash <path>...'
        return
    }

    if ($IsWindows) {
        try { Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction Stop } catch { }
        $useRecycleBin = $false
        try {
            $null = [Microsoft.VisualBasic.FileIO.FileSystem]
            $useRecycleBin = $true
        } catch {
            $useRecycleBin = $false
        }

        if ($useRecycleBin) {
            foreach ($itemPath in $Path) {
                if (-not (Test-Path -LiteralPath $itemPath)) {
                    Write-Error "trash: no such file: $itemPath"
                    continue
                }
                $item = Get-Item -LiteralPath $itemPath -Force -ErrorAction SilentlyContinue
                if (-not $item) {
                    Write-Error "trash: no such file: $itemPath"
                    continue
                }
                try {
                    if ($item.PSIsContainer) {
                        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory(
                            $item.FullName,
                            [Microsoft.VisualBasic.FileIO.UIOption]::OnlyErrorDialogs,
                            [Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin)
                    } else {
                        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile(
                            $item.FullName,
                            [Microsoft.VisualBasic.FileIO.UIOption]::OnlyErrorDialogs,
                            [Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin)
                    }
                    Write-Output "trashed: $itemPath"
                } catch {
                    Write-Error "trash: $($_.Exception.Message)"
                }
            }
            return
        }
    }

    if ($IsMacOS) {
        $trashDir = Join-Path $HOME '.Trash'
    } elseif ($IsLinux) {
        $xdgData = $env:XDG_DATA_HOME
        if ([string]::IsNullOrWhiteSpace($xdgData)) { $xdgData = Join-Path $HOME '.local/share' }
        $trashDir = Join-Path $xdgData 'Trash/files'
    } else {
        $trashDir = Join-Path $HOME '.Trash'
    }

    try {
        [void][System.IO.Directory]::CreateDirectory($trashDir)
    } catch {
        Write-Error "trash: cannot create trash directory: $trashDir"
        return
    }

    foreach ($itemPath in $Path) {
        if (-not (Test-Path -LiteralPath $itemPath)) {
            Write-Error "trash: no such file: $itemPath"
            continue
        }

        $name = Split-Path -Leaf $itemPath
        $target = Join-Path $trashDir $name
        $n = 1
        while (Test-Path -LiteralPath $target) {
            $target = Join-Path $trashDir "$name.$n"
            $n++
        }

        try {
            Move-Item -LiteralPath $itemPath -Destination $target -ErrorAction Stop
            Write-Output "trashed: $itemPath → $target"
        } catch {
            Write-Error "trash: $($_.Exception.Message)"
        }
    }
}

# ── HTTP status lookup ──────────────────────────────────────────────────────

# Look up an HTTP status code.
function httpstatus {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string]$Code,
        [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
        [string[]]$Rest
    )

    if (-not $PSBoundParameters.ContainsKey('Code') -or $Rest.Count -gt 0) {
        Write-Error 'usage: httpstatus <code>'
        return
    }

    $statuses = @{
        '200' = '200 OK'
        '201' = '201 Created'
        '202' = '202 Accepted'
        '204' = '204 No Content'
        '301' = '301 Moved Permanently'
        '302' = '302 Found'
        '304' = '304 Not Modified'
        '307' = '307 Temporary Redirect'
        '308' = '308 Permanent Redirect'
        '400' = '400 Bad Request'
        '401' = '401 Unauthorized'
        '403' = '403 Forbidden'
        '404' = '404 Not Found'
        '405' = '405 Method Not Allowed'
        '409' = '409 Conflict'
        '410' = '410 Gone'
        '418' = "418 I'm a teapot"
        '422' = '422 Unprocessable Content'
        '429' = '429 Too Many Requests'
        '500' = '500 Internal Server Error'
        '501' = '501 Not Implemented'
        '502' = '502 Bad Gateway'
        '503' = '503 Service Unavailable'
        '504' = '504 Gateway Timeout'
    }

    if ($statuses.ContainsKey($Code)) {
        Write-Output $statuses[$Code]
    } else {
        Write-Error "httpstatus: unknown code: $Code"
    }
}

# ── Text helpers ────────────────────────────────────────────────────────────

# Spell text with the NATO phonetic alphabet.
function nato {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
        [string[]]$Text
    )

    $alphabet = 'abcdefghijklmnopqrstuvwxyz'
    $names = @(
        'alpha', 'bravo', 'charlie', 'delta', 'echo', 'foxtrot', 'golf',
        'hotel', 'india', 'juliett', 'kilo', 'lima', 'mike', 'november',
        'oscar', 'papa', 'quebec', 'romeo', 'sierra', 'tango', 'uniform',
        'victor', 'whiskey', 'xray', 'yankee', 'zulu'
    )

    $joined = if ($Text) { $Text -join '' } else { '' }
    $joined = $joined.ToLowerInvariant()

    foreach ($rune in $joined.EnumerateRunes()) {
        $char = $rune.ToString()
        $index = $alphabet.IndexOf($char, [System.StringComparison]::Ordinal)
        if ($index -ge 0) {
            Write-Output $names[$index]
        } elseif ($char -eq ' ') {
            Write-Output ''
        } else {
            Write-Output $char
        }
    }
}

# Show the current date, time and calendar.
function rn {
    [CmdletBinding()]
    param()

    $dateCommand = Get-Command date -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($dateCommand -and -not $IsWindows) {
        & $dateCommand.Source '+%Y-%m-%d %H:%M:%S %Z'
    } else {
        Write-Output (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')
    }

    $cal = Get-Command cal -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cal) {
        & $cal.Source
        return
    }

    # Fallback for systems without cal (notably Windows): current-month view.
    $today = Get-Date
    $first = [DateTime]::new($today.Year, $today.Month, 1)
    $days = [DateTime]::DaysInMonth($today.Year, $today.Month)
    $title = $first.ToString('MMMM yyyy', [System.Globalization.CultureInfo]::InvariantCulture)
    $header = 'Su Mo Tu We Th Fr Sa'
    Write-Output ''
    Write-Output $title.PadLeft([int](($header.Length + $title.Length) / 2))
    Write-Output $header

    $firstWeekday = [int]$first.DayOfWeek
    $line = ' ' * (3 * $firstWeekday)
    for ($day = 1; $day -le $days; $day++) {
        $line += ('{0,2}' -f $day)
        if (($firstWeekday + $day) % 7 -eq 0 -or $day -eq $days) {
            Write-Output $line.TrimEnd()
            $line = ''
        } else {
            $line += ' '
        }
    }
}

# ── Git power-user helpers ──────────────────────────────────────────────────

# Create a quick WIP commit (no hooks).
function gwip {
    [CmdletBinding()]
    param()

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) {
        Write-Error 'gwip: git is required.'
        return
    }

    & $git.Source add -A
    if ($LASTEXITCODE -ne 0) { return }
    & $git.Source commit --no-verify -m '--wip-- [skip ci]'
}

# Undo the last WIP commit (soft reset).
function gunwip {
    [CmdletBinding()]
    param()

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) {
        Write-Error 'gunwip: git is required.'
        return
    }

    $subject = & $git.Source log -1 '--format=%s' 2>$null | Select-Object -First 1
    if ([string]$subject -eq '--wip-- [skip ci]') {
        & $git.Source reset HEAD~1
    } else {
        Write-Error 'gunwip: last commit is not a WIP commit'
    }
}

# Delete local branches already merged into the default branch.
function gbda {
    [CmdletBinding()]
    param()

    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) {
        Write-Error 'gbda: git is required.'
        return
    }

    $base = & $git.Source symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>$null | Select-Object -First 1
    if (-not [string]::IsNullOrWhiteSpace([string]$base)) {
        $base = ([string]$base) -replace '^origin/', ''
    } else {
        $base = ''
    }
    if ([string]::IsNullOrWhiteSpace([string]$base)) { $base = 'main' }

    $merged = @(& $git.Source branch --merged $base | ForEach-Object {
            $line = ([string]$_).TrimStart()
            if ($line -and $line -notmatch '^\*' -and $line -notmatch '^\+' -and $line -ne $base) { $line }
        })

    if ($merged.Count -eq 0) {
        Write-Output 'gbda: no merged branches to delete'
        return
    }

    & $git.Source branch -d -- @merged
}

# ── Network helpers ─────────────────────────────────────────────────────────

# Show listening TCP ports (lsof / ss / netstat).
function ports {
    [CmdletBinding()]
    param()

    $lsof = Get-Command lsof -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($lsof) {
        & $lsof.Source -nP -iTCP -sTCP:LISTEN
        return
    }

    $ss = Get-Command ss -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($ss) {
        & $ss.Source -ltnp
        return
    }

    $netstat = Get-Command netstat -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($netstat) {
        & $netstat.Source -an | Where-Object { $_ -match 'LISTEN' }
        return
    }

    Write-Error 'ports: lsof, ss, or netstat is required.'
}

# The generated DotfilesAliases module also defines a Linux-only `ports`
# function and the profile creates a global `ports` alias for it before this
# file is dot-sourced. PowerShell resolves aliases before functions, so remove
# the colliding alias here.
if (Get-Alias -Name ports -ErrorAction SilentlyContinue) {
    Remove-Item -Path Alias:ports -Force -ErrorAction SilentlyContinue
}

# Show the public IP address.
function myip {
    [CmdletBinding()]
    param()

    $curl = Get-Command curl -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $curl) {
        Write-Error 'myip: curl is required.'
        return
    }

    $result = & $curl.Source -fsS https://api.ipify.org 2>$null
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace((@($result) -join ''))) {
        $result = & $curl.Source -fsS https://ifconfig.me 2>$null
    }

    $text = (@($result) -join "`n").Trim()
    if ($text) { Write-Output $text } else { Write-Output '' }
}

# ── Secure clipboard ────────────────────────────────────────────────────────

# Copy to clipboard and auto-clear after N seconds (default 30).
function clip-secure {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [AllowEmptyString()]
        [string]$Text,
        [Parameter(Position = 1)]
        [string]$Timeout = '30'
    )

    begin {
        $parts = [System.Collections.Generic.List[string]]::new()
        $pipelineInput = $MyInvocation.ExpectingInput
    }
    process {
        if ($PSBoundParameters.ContainsKey('Text') -and -not [string]::IsNullOrEmpty($Text)) {
            $parts.Add([string]$Text)
        }
    }
    end {
        $value = if ($parts.Count -gt 0) {
            $parts -join [Environment]::NewLine
        } elseif ($pipelineInput) {
            ''
        } else {
            ([Console]::In.ReadToEnd()).TrimEnd([char[]]"`r`n")
        }
        $value = [string]$value

        $timeoutText = if ([string]::IsNullOrWhiteSpace($Timeout)) { '30' } else { $Timeout }
        $seconds = [double]0
        if (-not [double]::TryParse(
                $timeoutText,
                [System.Globalization.NumberStyles]::Float,
                [System.Globalization.CultureInfo]::InvariantCulture,
                [ref]$seconds) -or $seconds -lt 0) {
            Write-Error "clip-secure: invalid timeout: $timeoutText"
            return
        }

        clip $value
        Write-Output "Copied to clipboard (auto-clears in ${timeoutText}s)"

        # The timer runs in a detached pwsh process so the clear still happens
        # after this session exits (the equivalent of the fish background job).
        $sha = [System.Security.Cryptography.SHA256]::Create()
        try {
            $hash = [Convert]::ToBase64String(
                $sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($value)))
        } finally {
            $sha.Dispose()
        }

        $childScript = @'
$expectedHash = ([Console]::In.ReadToEnd()).Trim()
Start-Sleep -Seconds __DELAY__
try { $current = Get-Clipboard -Raw -ErrorAction Stop } catch { exit 0 }
if ($null -eq $current) { $current = '' }
$sha = [System.Security.Cryptography.SHA256]::Create()
try {
    $hash = [Convert]::ToBase64String($sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes([string]$current)))
} finally {
    $sha.Dispose()
}
if ($hash -ceq $expectedHash) {
    try {
        Set-Clipboard -Value '' -ErrorAction Stop
    } catch {
        if ($IsMacOS) {
            '' | & pbcopy
        } elseif ($IsWindows) {
            '' | & clip.exe
        } elseif (Get-Command wl-copy -ErrorAction SilentlyContinue) {
            & wl-copy --clear
        } elseif (Get-Command xclip -ErrorAction SilentlyContinue) {
            '' | & xclip -selection clipboard
        } elseif (Get-Command xsel -ErrorAction SilentlyContinue) {
            '' | & xsel --clipboard --input
        }
    }
}
'@

        $delay = $seconds.ToString([System.Globalization.CultureInfo]::InvariantCulture)
        $script = $childScript.Replace('__DELAY__', $delay)
        $encodedCommand = [Convert]::ToBase64String(
            [System.Text.Encoding]::Unicode.GetBytes($script))

        $pwshPath = $null
        try { $pwshPath = [Environment]::ProcessPath } catch { }
        if ([string]::IsNullOrWhiteSpace($pwshPath)) {
            try { $pwshPath = (Get-Process -Id $PID).Path } catch { }
        }
        if ([string]::IsNullOrWhiteSpace($pwshPath)) {
            Write-Warning 'clip-secure: cannot locate pwsh to schedule the clipboard clear'
            return
        }

        try {
            $psi = [System.Diagnostics.ProcessStartInfo]::new()
            $psi.FileName = $pwshPath
            $psi.UseShellExecute = $false
            $psi.RedirectStandardInput = $true
            $psi.RedirectStandardOutput = $true
            $psi.RedirectStandardError = $true
            $psi.CreateNoWindow = $true
            foreach ($argument in @('-NoLogo', '-NoProfile', '-NonInteractive', '-EncodedCommand', $encodedCommand)) {
                [void]$psi.ArgumentList.Add($argument)
            }
            $process = [System.Diagnostics.Process]::Start($psi)
            if ($process) {
                $process.StandardInput.WriteLine($hash)
                $process.StandardInput.Close()
                $process.Dispose()
            }
        } catch {
            Write-Warning "clip-secure: could not schedule the clipboard clear: $($_.Exception.Message)"
        }
    }
}
