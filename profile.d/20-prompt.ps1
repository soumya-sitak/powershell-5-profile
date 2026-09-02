# ---------------------------------------------------------------------------
#  20-prompt : minimal single-line git-aware prompt
# ---------------------------------------------------------------------------
#   ~/Documents/WindowsPowerShell (main) >
# ---------------------------------------------------------------------------

$script:GitRootCache = @{}
$script:LastHistoryId = -1

function Get-GitRoot {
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

    $stashLog = Join-Path $Root '.git\logs\refs\stash'
    if (Test-Path -LiteralPath $stashLog) {
        try { $info.Stash = @(Get-Content -LiteralPath $stashLog -ErrorAction Stop).Count } catch { }
    }

    $info
}

function Format-PromptPath {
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
        $parts = @($parts[0], '...') + $tail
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
    $h = Get-History -Count 1 -ErrorAction SilentlyContinue
    if (-not $h) { return $null }
    if ($h.Id -eq $script:LastHistoryId) { return $null }
    $script:LastHistoryId = $h.Id
    $span = $h.EndExecutionTime - $h.StartExecutionTime
    if ($span.TotalMilliseconds -lt $PSProfile.MinDurationMs) { return $null }
    Format-Duration $span
}

function prompt {
    $ok       = $?
    $exitCode = $LASTEXITCODE

    $t   = $Global:PSTheme
    $rst = $Global:RESET
    $bld = $Global:BOLD

    $cwd = $ExecutionContext.SessionState.Path.CurrentLocation
    Update-DirectoryFrecency $cwd.Path

    # Build prompt parts
    $parts = @()

    # Path
    $shown = if ($cwd.Provider.Name -eq 'FileSystem') {
        Format-PromptPath -Path $cwd.Path -MaxSegments $PSProfile.MaxPathSegments
    } else {
        $cwd.Path
    }
    $parts += $shown

    # Git status
    if ($PSProfile.GitPrompt -and $cwd.Provider.Name -eq 'FileSystem') {
        $root = Get-GitRoot $cwd.Path
        if ($root) {
            $repo = $null
            try { $repo = Get-GitPromptInfo -Root $root } catch { }
            if ($repo) {
                $gitStatus = "($($repo.Branch)"
                $flags = @()
                if ($repo.Staged)    { $flags += "+$($repo.Staged)" }
                if ($repo.Modified)  { $flags += "~$($repo.Modified)" }
                if ($repo.Untracked) { $flags += "?$($repo.Untracked)" }
                if ($repo.Conflict)  { $flags += "!$($repo.Conflict)" }
                if ($repo.Stash)     { $flags += "\$$($repo.Stash)" }
                if ($repo.Ahead)     { $flags += "^$($repo.Ahead)" }
                if ($repo.Behind)    { $flags += "v$($repo.Behind)" }
                if ($flags.Count -gt 0) { $gitStatus += " " + ($flags -join ' ') }
                $gitStatus += ")"
                $parts += $gitStatus
            }
        }
    }

    # Virtual env
    if ($env:VIRTUAL_ENV) {
        $parts += "(py: $(Split-Path -Leaf $env:VIRTUAL_ENV))"
    }

    # Duration
    $duration = Get-LastCommandDuration
    if ($duration) {
        $parts += "[$duration]"
    }

    # Exit code if non-zero
    if (-not $ok -and $exitCode) {
        $parts += "[exit $exitCode]"
    }

    # Time
    if ($PSProfile.ShowClock) {
        $parts += "[$(Get-Date -Format $PSProfile.ClockFormat)]"
    }

    # Join with spaces and add prompt char
    $promptStr = ($parts -join ' ') + ' > '

    Set-WindowTitle $cwd.Path
    $global:LASTEXITCODE = $exitCode
    $promptStr
}

function Set-WindowTitle {
    param([string]$Path)
    try {
        $leaf = if ($Path -eq $HOME) { '~' } else { Split-Path -Leaf $Path }
        $Host.UI.RawUI.WindowTitle = "$leaf - PowerShell"
    } catch { }
}