# ---------------------------------------------------------------------------
#  20-prompt : two-line, git-aware, right-aligned prompt
# ---------------------------------------------------------------------------
#
#   /- soumya  ~/Documents/WindowsPowerShell  * main +1 ~2 ?3 ^1     1.24s  ok  09:41:07
#   \-> _
#
# ---------------------------------------------------------------------------

$Global:IsAdminSession = try {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
} catch { $false }

$script:GitRootCache = @{}
$script:LastHistoryId = -1
$script:LastLocation  = $null

function Get-GitRoot {
    <#  Walk up looking for .git. Cached, since repo layout rarely changes.  #>
    param([string]$Path)
    if (-not $Path) { return $null }
    if ($script:GitRootCache.ContainsKey($Path)) { return $script:GitRootCache[$Path] }

    $root = $null
    $dir = $Path
    while ($dir) {
        if (Test-Path -LiteralPath (Join-Path $dir '.git')) { $root = $dir; break }
        $parent = Split-Path -Parent $dir
        if ($parent -eq $dir) { break }
        $dir = $parent
    }

    if ($script:GitRootCache.Count -gt 256) { $script:GitRootCache.Clear() }
    $script:GitRootCache[$Path] = $root
    $root
}

function Get-GitPromptInfo {
    <#  Branch + working-tree counts, parsed from a single git invocation.  #>
    param([string]$Root)

    $info = [ordered]@{
        Branch = ''; Ahead = 0; Behind = 0
        Staged = 0; Modified = 0; Untracked = 0; Conflict = 0; Stash = 0
        Detached = $false
    }

    $lines = & git --no-optional-locks status --porcelain=v1 --branch 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $lines) { return $null }

    foreach ($line in $lines) {
        if ($line.StartsWith('## ')) {
            $head = $line.Substring(3)
            # A repo with zero commits reports "## No commits yet on main".
            if ($head -match '^No commits yet on (?<b>.+)$') {
                $info.Branch = $Matches['b'] + ' (empty)'
                continue
            }
            if ($head -match '^(?<b>[^\.]+?)(\.\.\.(?<u>\S+))?(\s+\[(?<t>.+)\])?$') {
                $info.Branch = $Matches['b']
                if ($Matches['t']) {
                    if ($Matches['t'] -match 'ahead (\d+)')  { $info.Ahead  = [int]$Matches[1] }
                    if ($Matches['t'] -match 'behind (\d+)') { $info.Behind = [int]$Matches[1] }
                }
            } else {
                $info.Branch = $head
            }
            if ($info.Branch -like 'HEAD*') {
                $info.Detached = $true
                $sha = (& git --no-optional-locks rev-parse --short HEAD 2>$null)
                if ($sha) { $info.Branch = "$sha" }
            }
            continue
        }

        $x = $line[0]; $y = $line[1]
        if ($x -eq '?' -and $y -eq '?') { $info.Untracked++; continue }
        if ($x -eq 'U' -or $y -eq 'U' -or ($x -eq 'A' -and $y -eq 'A') -or ($x -eq 'D' -and $y -eq 'D')) {
            $info.Conflict++; continue
        }
        if ($x -ne ' ') { $info.Staged++ }
        if ($y -ne ' ') { $info.Modified++ }
    }

    # Reading the reflog directly avoids a second git process just for stashes.
    $stashLog = Join-Path $Root '.git\logs\refs\stash'
    if (Test-Path -LiteralPath $stashLog) {
        try { $info.Stash = @(Get-Content -LiteralPath $stashLog -ErrorAction Stop).Count } catch { }
    }

    $info
}

function Format-PromptPath {
    <#  ~ substitution plus middle-ellipsis for deep trees.  #>
    param([string]$Path, [int]$MaxSegments = 4)

    $homeDir = $HOME.TrimEnd('\')
    if ($Path -eq $homeDir) { return '~' }

    $display = $Path
    if ($Path.StartsWith($homeDir + '\', [StringComparison]::OrdinalIgnoreCase)) {
        $display = '~\' + $Path.Substring($homeDir.Length + 1)
    }

    $parts = $display -split '\\'
    if ($parts.Count -gt $MaxSegments) {
        $tail = $parts[($parts.Count - ($MaxSegments - 1))..($parts.Count - 1)]
        $parts = @($parts[0], [string]$Global:PSGlyph.Ellipsis) + $tail
    }
    $parts -join '\'
}

function Format-Duration {
    param([TimeSpan]$Span)
    $ms = $Span.TotalMilliseconds
    if ($ms -lt 1000)  { return ('{0:0}ms'   -f $ms) }
    if ($ms -lt 60000) { return ('{0:0.00}s' -f $Span.TotalSeconds) }
    if ($Span.TotalHours -lt 1) { return ('{0:0}m{1:00}s' -f $Span.Minutes, $Span.Seconds) }
    '{0:0}h{1:00}m' -f [Math]::Floor($Span.TotalHours), $Span.Minutes
}

function Get-LastCommandDuration {
    <#  Null unless a *new* command finished, so bare Enter shows nothing.  #>
    $h = Get-History -Count 1 -ErrorAction SilentlyContinue
    if (-not $h) { return $null }
    if ($h.Id -eq $script:LastHistoryId) { return $null }
    $script:LastHistoryId = $h.Id
    $span = $h.EndExecutionTime - $h.StartExecutionTime
    if ($span.TotalMilliseconds -lt $PSProfile.MinDurationMs) { return $null }
    Format-Duration $span
}

function prompt {
    # These two must be sampled before anything else runs.
    $ok       = $?
    $exitCode = $LASTEXITCODE

    # Read the globals through $Global: once, into locals with names too long to
    # collide. PowerShell variable lookup is case-insensitive and walks parent
    # scopes, so an unqualified $g here would resolve to a caller's $g.
    $t   = $Global:PSTheme
    $gl  = $Global:PSGlyph
    $rst = $Global:RESET
    $bld = $Global:BOLD

    $cwd = $ExecutionContext.SessionState.Path.CurrentLocation
    Update-DirectoryFrecency $cwd.Path

    # ---- left ------------------------------------------------------------
    $left = [System.Text.StringBuilder]::new()
    [void]$left.Append($t.Frame).Append($gl.TopLeft).Append($gl.Dash).Append(' ')

    if ($IsAdminSession) {
        [void]$left.Append($t.Err).Append($gl.Admin).Append(' ')
    }
    if ($PSProfile.ShowUser) {
        [void]$left.Append($t.User).Append($bld).Append($env:USERNAME).Append($rst)
        if ($PSProfile.ShowHost) {
            [void]$left.Append($t.Muted).Append('@').Append($t.User).Append($env:COMPUTERNAME.ToLower())
        }
        [void]$left.Append(' ').Append($t.Frame).Append($gl.Separator).Append(' ')
    }

    $shown = if ($cwd.Provider.Name -eq 'FileSystem') {
        Format-PromptPath -Path $cwd.Path -MaxSegments $PSProfile.MaxPathSegments
    } else {
        $cwd.Path
    }
    [void]$left.Append($t.Path).Append($bld).Append($shown).Append($rst)

    # ---- git -------------------------------------------------------------
    if ($PSProfile.GitPrompt -and $cwd.Provider.Name -eq 'FileSystem') {
        $root = Get-GitRoot $cwd.Path
        if ($root) {
            $repo = $null
            try { $repo = Get-GitPromptInfo -Root $root } catch { }
            if ($repo) {
                $clean = ($repo.Staged + $repo.Modified + $repo.Untracked + $repo.Conflict) -eq 0
                $branchColor = if ($repo.Conflict) { $t.Err } elseif ($clean) { $t.Git } else { $t.Warn }

                [void]$left.Append('  ').Append($branchColor).Append($gl.Branch).Append(' ').Append($repo.Branch)
                if ($repo.Detached) { [void]$left.Append($t.Muted).Append(' detached') }

                if ($repo.Staged)    { [void]$left.Append($t.Ok).Append(' ').Append($gl.Staged).Append($repo.Staged) }
                if ($repo.Modified)  { [void]$left.Append($t.Warn).Append(' ').Append($gl.Modified).Append($repo.Modified) }
                if ($repo.Untracked) { [void]$left.Append($t.Info).Append(' ').Append($gl.Untracked).Append($repo.Untracked) }
                if ($repo.Conflict)  { [void]$left.Append($t.Err).Append(' ').Append($gl.Conflict).Append($repo.Conflict) }
                if ($repo.Stash)     { [void]$left.Append($t.Accent).Append(' ').Append($gl.Stash).Append($repo.Stash) }
                if ($repo.Ahead)     { [void]$left.Append($t.Accent).Append(' ').Append($gl.Ahead).Append($repo.Ahead) }
                if ($repo.Behind)    { [void]$left.Append($t.Accent).Append(' ').Append($gl.Behind).Append($repo.Behind) }
                if ($clean -and -not ($repo.Ahead + $repo.Behind + $repo.Stash)) {
                    [void]$left.Append($t.Ok).Append(' ').Append($gl.Ok)
                }
            }
        }
    }

    # ---- context (virtualenv) ---------------------------------------------
    if ($env:VIRTUAL_ENV) {
        [void]$left.Append('  ').Append($t.Info).Append('py:').Append((Split-Path -Leaf $env:VIRTUAL_ENV))
    }
    [void]$left.Append($rst)

    # ---- right -----------------------------------------------------------
    $rightParts = @()
    $duration = Get-LastCommandDuration
    if ($duration) { $rightParts += "$($t.Time)$($gl.Timer) $duration" }

    if ($ok -and ($null -eq $exitCode -or $exitCode -eq 0)) {
        $rightParts += "$($t.Ok)$($gl.Ok)"
    } else {
        $code = if ($exitCode) { " $exitCode" } else { '' }
        $rightParts += "$($t.Err)$($gl.Fail)$code"
    }

    if ($PSProfile.ShowClock) {
        $rightParts += "$($t.Muted)$($gl.Clock) $(Get-Date -Format $PSProfile.ClockFormat)"
    }

    $right   = ($rightParts -join "$($t.Frame) $($gl.Separator) ") + $rst
    $leftStr = $left.ToString()

    # Pad the two halves apart with a rule, but only when the window is wide
    # enough that it would not wrap.
    $width = Get-ConsoleWidth
    $gap   = $width - (Get-VisibleLength $leftStr) - (Get-VisibleLength $right) - 2
    $line1 = if ($gap -ge 2) {
        "$leftStr $($t.Frame)$([string]$gl.Dash * $gap)$rst $right"
    } else {
        $leftStr
    }

    # ---- input line -------------------------------------------------------
    $arrowColor = if ($ok -and ($null -eq $exitCode -or $exitCode -eq 0)) { $t.Ok } else { $t.Err }
    $line2 = "$($t.Frame)$($gl.BottomLeft)$($gl.Dash)$arrowColor$bld$($gl.Arrow)$rst "

    Set-WindowTitle $cwd.Path

    $global:LASTEXITCODE = $exitCode
    "`n$line1`n$line2"
}

function Set-WindowTitle {
    param([string]$Path)
    try {
        $leaf = if ($Path -eq $HOME) { '~' } else { Split-Path -Leaf $Path }
        $prefix = if ($IsAdminSession) { 'Admin | ' } else { '' }
        $Host.UI.RawUI.WindowTitle = "$prefix$leaf - PowerShell"
    } catch { }
}
