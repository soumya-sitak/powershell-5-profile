# ---------------------------------------------------------------------------
#  50-utils : everyday helper commands
# ---------------------------------------------------------------------------

function New-DirectoryAndEnter {
    <#  mkcd build\output  -> creates the tree and cds into it.  #>
    [CmdletBinding()]
    param([Parameter(Mandatory, Position = 0)][string]$Path)
    $d = New-Item -ItemType Directory -Path $Path -Force
    Set-Location -LiteralPath $d.FullName
}

function New-EmptyFile {
    <#  touch: create empty files, or bump the timestamp of existing ones.  #>
    [CmdletBinding()]
    param([Parameter(Mandatory, ValueFromRemainingArguments)][string[]]$Path)
    foreach ($p in $Path) {
        if (Test-Path -LiteralPath $p) {
            (Get-Item -LiteralPath $p).LastWriteTime = Get-Date
        } else {
            $parent = Split-Path -Parent $p
            if ($parent -and -not (Test-Path -LiteralPath $parent)) {
                New-Item -ItemType Directory -Path $parent -Force | Out-Null
            }
            New-Item -ItemType File -Path $p -Force | Out-Null
        }
    }
}

function Get-CommandPath {
    <#  which git  -> resolved executable path (or function definition).  #>
    [CmdletBinding()]
    param([Parameter(Mandatory, Position = 0)][string]$Name)
    $cmds = @(Get-Command $Name -All -ErrorAction SilentlyContinue)
    if (-not $cmds) { Write-Host "  '$Name' not found" -ForegroundColor Yellow; return }
    foreach ($c in $cmds) {
        $target = if ($c.Source) { $c.Source } elseif ($c.Definition) { $c.Definition } else { '' }
        [pscustomobject]@{ Name = $c.Name; Type = $c.CommandType; Path = $target }
    }
}

function Search-Text {
    <#
        .SYNOPSIS
        Recursive text search with colourised, grouped output.

        .EXAMPLE
        grep TODO
        grep 'function \w+' -Include *.ps1 -Context 1
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)][string]$Pattern,
        [Parameter(Position = 1)][string]$Path = '.',
        [string[]]$Include = @('*'),
        [int]$Context = 0,
        [switch]$CaseSensitive
    )

    $files = Get-ChildItem -LiteralPath $Path -Recurse -File -Include $Include -ErrorAction SilentlyContinue
    $hits = $files | Select-String -Pattern $Pattern -Context $Context -CaseSensitive:$CaseSensitive

    $t = $PSTheme
    $currentFile = ''
    foreach ($h in $hits) {
        if ($h.Path -ne $currentFile) {
            $currentFile = $h.Path
            Write-Host ''
            Write-Host ("  {0}{1}{2}" -f $t.Path, (Resolve-Path -Relative $h.Path), $RESET)
        }
        $text = $h.Line.Trim()
        Write-Host ("   {0}{1,5}{2}  {3}" -f $t.Overlay, $h.LineNumber, $RESET, $text)
    }
    if (-not $hits) { Write-Host "  no matches" -ForegroundColor DarkGray }
}

function Find-FileByName {
    <#  fd config  -> recursive filename search.  #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)][string]$Name,
        [Parameter(Position = 1)][string]$Path = '.'
    )
    Get-ChildItem -LiteralPath $Path -Recurse -Filter "*$Name*" -ErrorAction SilentlyContinue |
        Select-Object -ExpandProperty FullName
}

function Invoke-Elevated {
    <#
        .SYNOPSIS
        Re-run a command in an elevated PowerShell window.

        .EXAMPLE
        sudo notepad C:\Windows\System32\drivers\etc\hosts
    #>
    [CmdletBinding()]
    param([Parameter(ValueFromRemainingArguments)][string[]]$Command)

    if (-not $Command) {
        Start-Process -FilePath (Get-Process -Id $PID).Path -Verb RunAs -ArgumentList '-NoExit', '-NoLogo'
        return
    }
    $joined = $Command -join ' '
    Start-Process -FilePath (Get-Process -Id $PID).Path -Verb RunAs `
        -ArgumentList '-NoExit', '-NoLogo', '-Command', $joined
}

function Get-TopProcess {
    <#  top: the heaviest processes by memory or CPU.  #>
    [CmdletBinding()]
    param(
        [ValidateSet('Memory', 'CPU')][string]$By = 'Memory',
        [int]$Top = 12
    )
    $sort = if ($By -eq 'CPU') { 'CPU' } else { 'WorkingSet64' }
    Get-Process | Sort-Object $sort -Descending | Select-Object -First $Top @(
        @{ N = 'Name';   E = { $_.ProcessName } }
        @{ N = 'Id';     E = { $_.Id } }
        @{ N = 'Memory'; E = { Format-FileSize $_.WorkingSet64 } }
        @{ N = 'CPU(s)'; E = { if ($_.CPU) { [Math]::Round($_.CPU, 1) } else { 0 } } }
    )
}

function Stop-ProcessByName {
    <#  killp chrome  -> confirm, then kill every matching process.  #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param([Parameter(Mandatory, Position = 0)][string]$Name)
    $procs = @(Get-Process -Name "*$Name*" -ErrorAction SilentlyContinue)
    if (-not $procs) { Write-Host "  no process matching '$Name'" -ForegroundColor Yellow; return }
    foreach ($p in $procs) {
        if ($PSCmdlet.ShouldProcess("$($p.ProcessName) ($($p.Id))", 'Stop')) {
            Stop-Process -Id $p.Id -Force
        }
    }
}

function Get-PublicIP {
    <#  Public IP plus rough geolocation.  #>
    [CmdletBinding()]
    param()
    try {
        Invoke-RestMethod -Uri 'https://ipinfo.io/json' -TimeoutSec 8 |
            Select-Object ip, city, region, country, org
    } catch {
        Write-Host "  lookup failed: $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Get-Weather {
    <#  Terminal weather via wttr.in.  #>
    [CmdletBinding()]
    param([Parameter(Position = 0)][string]$Location = '', [switch]$Detailed)
    $fmt = if ($Detailed) { '' } else { '?0QT' }
    try {
        (Invoke-WebRequest -Uri "https://wttr.in/$Location$fmt" -UserAgent 'curl' -TimeoutSec 10).Content
    } catch {
        Write-Host "  weather unavailable: $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Get-FileHashShort {
    <#  hash file.zip  -> SHA256 by default.  #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)][string]$Path,
        [ValidateSet('SHA256', 'SHA1', 'MD5', 'SHA512')][string]$Algorithm = 'SHA256'
    )
    (Get-FileHash -LiteralPath $Path -Algorithm $Algorithm).Hash.ToLower()
}

function Get-SystemUptime {
    [CmdletBinding()]
    param()
    $boot = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime
    $span = (Get-Date) - $boot
    [pscustomobject]@{
        BootedAt = $boot
        Uptime   = '{0}d {1}h {2}m' -f $span.Days, $span.Hours, $span.Minutes
    }
}

function Show-EnvironmentPath {
    <#  path: PATH entries, one per line, missing ones flagged.  #>
    [CmdletBinding()]
    param()
    $t = $PSTheme
    foreach ($p in ($env:PATH -split ';' | Where-Object { $_ })) {
        $exists = Test-Path -LiteralPath $p
        $mark   = if ($exists) { "$($t.Ok)$($Global:PSGlyph.Ok)" } else { "$($t.Err)$($Global:PSGlyph.Fail)" }
        Write-Host ("  {0}{1}  {2}{3}{4}" -f $mark, $RESET, $(if ($exists) { $t.Text } else { $t.Overlay }), $p, $RESET)
    }
}

function Get-HistorySearch {
    <#  hist docker  -> past commands containing a term.  #>
    [CmdletBinding()]
    param([Parameter(Position = 0)][string]$Match, [int]$Last = 40)
    $items = Get-History
    if ($Match) { $items = $items | Where-Object CommandLine -Match ([regex]::Escape($Match)) }
    $items | Select-Object -Last $Last Id, CommandLine
}

function Edit-Profile {
    <#  Open the whole profile folder in your editor of choice.  #>
    [CmdletBinding()]
    param([switch]$Main)
    $target = if ($Main) { $PROFILE } else { $PSProfile.Root }
    & (Get-PreferredEditor) $target
}

function Invoke-ProfileReload {
    <#  Re-run the profile in the current session.  #>
    [CmdletBinding()]
    param()
    . $PROFILE
    Write-Host "  profile reloaded" -ForegroundColor Green
}

function Measure-ProfileStartup {
    <#  Cold-start timing across N fresh PowerShell processes.  #>
    [CmdletBinding()]
    param([int]$Iterations = 3)
    $exe = (Get-Process -Id $PID).Path
    $times = foreach ($i in 1..$Iterations) {
        (Measure-Command { & $exe -NoLogo -Command 'exit' }).TotalMilliseconds
    }
    [pscustomobject]@{
        Runs      = $Iterations
        AverageMs = [Math]::Round(($times | Measure-Object -Average).Average, 1)
        MinMs     = [Math]::Round(($times | Measure-Object -Minimum).Minimum, 1)
        MaxMs     = [Math]::Round(($times | Measure-Object -Maximum).Maximum, 1)
        ThisSessionMs = $PSProfile.LoadTimeMs
    }
}

function Test-Glyph {
    <#
        .SYNOPSIS
        Render the prompt glyph set so you can spot missing font coverage.
        Boxes or question marks mean the font lacks that character.
    #>
    [CmdletBinding()]
    param()
    Write-Host ''
    Write-Host "  Active set: $(if ($PSProfile.NerdFont) { 'nerd' } else { 'standard' })" -ForegroundColor Cyan
    foreach ($k in ($Global:PSGlyph.Keys | Sort-Object)) {
        Write-Host ("   {0,-12} [{1}]" -f $k, $Global:PSGlyph[$k])
    }
    Write-Host ''
    Write-Host "  If any box above renders as a placeholder, install a Nerd Font" -ForegroundColor DarkGray
    Write-Host "  or keep NerdFont = false in profile.config.json." -ForegroundColor DarkGray
    Write-Host ''
}

function Install-ProfileExtras {
    <#
        .SYNOPSIS
        Install the optional modules and fonts this profile can take advantage of.

        .DESCRIPTION
        Nothing here is required. PSReadLine 2.3+ unlocks predictive IntelliSense
        and the ListView popup; a Nerd Font unlocks the richer glyph set.
    #>
    [CmdletBinding()]
    param([switch]$IncludeFont)

    Write-Host ''
    Write-Host '  Installing optional extras...' -ForegroundColor Cyan

    if ($PSReadLineVersion -lt [version]'2.2.0') {
        Write-Host "  - PSReadLine $PSReadLineVersion -> 2.3.x (enables predictions)" -ForegroundColor DarkGray
        Install-Module PSReadLine -MinimumVersion 2.3.4 -Scope CurrentUser -Force -AllowPrerelease:$false -SkipPublisherCheck
    } else {
        Write-Host "  - PSReadLine $PSReadLineVersion already current" -ForegroundColor DarkGray
    }

    if ($IncludeFont) {
        if (Get-Command winget -ErrorAction SilentlyContinue) {
            Write-Host '  - Cascadia Code NF via winget' -ForegroundColor DarkGray
            winget install --id Microsoft.CascadiaCode --accept-source-agreements --accept-package-agreements
            Write-Host '    then set the terminal font to "CaskaydiaCove Nerd Font" and run: Set-ProfileOption NerdFont $true -Persist' -ForegroundColor DarkGray
        } else {
            Write-Host '  - winget unavailable; install a Nerd Font manually from nerdfonts.com' -ForegroundColor Yellow
        }
    }

    Write-Host '  Done. Restart PowerShell to pick up changes.' -ForegroundColor Green
    Write-Host ''
}
