# ---------------------------------------------------------------------------
#  40-navigation : frecency-ranked directory jumping + colourised listings
# ---------------------------------------------------------------------------

$Global:PSDirDb      = Join-Path $env:LOCALAPPDATA 'PSProfile\directories.json'
$Global:PSDirFrecency = @{}
$script:DirDirty      = 0
$script:PrevLocation  = $null

function Import-DirectoryFrecency {
    if (-not (Test-Path -LiteralPath $PSDirDb)) { return }
    try {
        $raw = Get-Content -LiteralPath $PSDirDb -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($p in $raw.PSObject.Properties) {
            $Global:PSDirFrecency[$p.Name] = @{
                Count = [int]$p.Value.Count
                Last  = [datetime]$p.Value.Last
            }
        }
    } catch { }
}

function Save-DirectoryFrecency {
    try {
        $dir = Split-Path -Parent $PSDirDb
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }

        # Keep the database small: drop the long tail before writing.
        $top = Get-FrecentDirectory -All | Select-Object -First 400
        $obj = [ordered]@{}
        foreach ($e in $top) { $obj[$e.Path] = @{ Count = $e.Count; Last = $e.Last.ToString('o') } }
        ($obj | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath $PSDirDb -Encoding UTF8
        $script:DirDirty = 0
    } catch { }
}

function Update-DirectoryFrecency {
    param([string]$Path)
    if (-not $Path -or $Path -eq $script:PrevLocation) { return }
    $script:PrevLocation = $Path
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) { return }
    if ($Path -eq $HOME) { return }

    if ($Global:PSDirFrecency.ContainsKey($Path)) {
        $Global:PSDirFrecency[$Path].Count++
        $Global:PSDirFrecency[$Path].Last = Get-Date
    } else {
        $Global:PSDirFrecency[$Path] = @{ Count = 1; Last = Get-Date }
    }

    $script:DirDirty++
    if ($script:DirDirty -ge 15) { Save-DirectoryFrecency }
}

function Get-FrecentDirectory {
    <#
        .SYNOPSIS
        Rank visited directories by frequency decayed over time.
    #>
    [CmdletBinding()]
    param([string]$Match, [switch]$All)

    $now = Get-Date
    $results = foreach ($k in $Global:PSDirFrecency.Keys) {
        if ($Match -and $k -notlike "*$Match*") { continue }
        $e = $Global:PSDirFrecency[$k]
        $ageDays = ($now - $e.Last).TotalDays
        $decay = 1 / (1 + [Math]::Max($ageDays, 0) * 0.35)
        [pscustomobject]@{
            Path  = $k
            Count = $e.Count
            Last  = $e.Last
            Score = [Math]::Round($e.Count * $decay, 3)
        }
    }
    $ranked = $results | Sort-Object Score -Descending
    if ($All) { return $ranked }
    $ranked | Where-Object { Test-Path -LiteralPath $_.Path }
}

function Set-FrecentLocation {
    <#
        .SYNOPSIS
        Jump to the highest ranked visited directory matching a term.

        .EXAMPLE
        j powershell        # cd to the best match
        j -List proj        # show candidates instead of jumping
    #>
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)][string]$Match,
        [switch]$List
    )

    if (-not $Match) { Get-FrecentDirectory | Select-Object -First 15 | Format-Table -AutoSize; return }

    $hits = @(Get-FrecentDirectory -Match $Match)
    if (-not $hits) {
        Write-Host "  no visited directory matches '$Match'" -ForegroundColor Yellow
        return
    }
    if ($List) { $hits | Select-Object -First 20 | Format-Table -AutoSize; return }

    # Directories can vanish between ranking and jumping; drop dead entries.
    foreach ($hit in $hits) {
        try {
            Set-Location -LiteralPath $hit.Path -ErrorAction Stop
            return
        } catch {
            $Global:PSDirFrecency.Remove($hit.Path)
        }
    }
    Write-Host "  every match for '$Match' has been deleted" -ForegroundColor Yellow
}

function Set-LocationUp {
    <#  up 3  ->  cd ..\..\..  #>
    [CmdletBinding()]
    param([Parameter(Position = 0)][int]$Levels = 1)
    $path = (Get-Location).Path
    for ($i = 0; $i -lt $Levels; $i++) {
        $parent = Split-Path -Parent $path
        if (-not $parent) { break }
        $path = $parent
    }
    Set-Location -LiteralPath $path
}

# ---------------------------------------------------------------------------
#  Colourised directory listing
# ---------------------------------------------------------------------------

function Format-FileSize {
    param([long]$Bytes)
    if ($Bytes -lt 1024)      { return ('{0}B' -f $Bytes) }
    if ($Bytes -lt 1048576)   { return ('{0:0.#}K' -f ($Bytes / 1024)) }
    if ($Bytes -lt 1073741824){ return ('{0:0.#}M' -f ($Bytes / 1048576)) }
    '{0:0.##}G' -f ($Bytes / 1073741824)
}

function Get-ColorfulChildItem {
    <#
        .SYNOPSIS
        Directory listing with human sizes, directories first (minimal colors).

        .PARAMETER All
        Include hidden and system entries.

        .EXAMPLE
        ll
        ll C:\Windows -All
    #>
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)][string]$Path = '.',
        [switch]$All
    )

    $items = @(Get-ChildItem -LiteralPath $Path -Force:$All -ErrorAction SilentlyContinue |
        Sort-Object @{ Expression = { -not $_.PSIsContainer } }, Name)

    if (-not $items) { Write-Host "  (empty)" -ForegroundColor DarkGray; return }

    Write-Host ''
    foreach ($i in $items) {
        $isDir = $i.PSIsContainer
        $hidden = $i.Attributes -band [IO.FileAttributes]::Hidden

        if ($isDir) {
            $color = 'Cyan'
            $size  = '     -'
            $name  = $i.Name + '\'
        } else {
            $color = 'White'
            $size  = (Format-FileSize $i.Length).PadLeft(6)
            $name  = $i.Name
        }
        if ($hidden) { $color = 'DarkGray' }

        $stamp = $i.LastWriteTime.ToString('dd MMM HH:mm')
        Write-Host ("  {0,6}  {1}  {2}" -f $size, $stamp, $name) -ForegroundColor $color
    }

    $dirs  = @($items | Where-Object PSIsContainer).Count
    $files = $items.Count - $dirs
    $bytes = ($items | Where-Object { -not $_.PSIsContainer } | Measure-Object Length -Sum).Sum
    Write-Host ("  {0} dirs {1} files {2}" -f $dirs, $files, (Format-FileSize ([long]$bytes)))
    Write-Host ''
}
