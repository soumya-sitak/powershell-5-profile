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

$Global:PSExtColors = @{}
function Register-ExtColor {
    param([string]$Slot, [string[]]$Extensions)
    foreach ($e in $Extensions) { $Global:PSExtColors[$e] = $Slot }
}

Register-ExtColor Exe     @('.exe', '.msi', '.bat', '.cmd', '.com', '.ps1', '.psm1', '.psd1', '.sh')
Register-ExtColor Archive @('.zip', '.7z', '.rar', '.tar', '.gz', '.bz2', '.xz', '.jar', '.nupkg', '.iso')
Register-ExtColor Code    @('.js', '.ts', '.tsx', '.jsx', '.py', '.java', '.cs', '.go', '.rs', '.rb', '.php', '.c', '.cpp', '.h', '.sql')
Register-ExtColor Doc     @('.md', '.txt', '.json', '.xml', '.yml', '.yaml', '.toml', '.ini', '.csv', '.log', '.pdf', '.docx', '.xlsx')
Register-ExtColor Media   @('.png', '.jpg', '.jpeg', '.gif', '.svg', '.ico', '.bmp', '.webp', '.mp3', '.mp4', '.mkv', '.wav', '.mov')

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
        Directory listing with per-type colours, human sizes, directories first.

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

    $t = $PSTheme
    Write-Host ''
    foreach ($i in $items) {
        $isDir = $i.PSIsContainer
        $hidden = $i.Attributes -band [IO.FileAttributes]::Hidden

        if ($isDir) {
            $color = $t.Dir
            $size  = '     -'
            $name  = $i.Name + '\'
        } else {
            $slot  = $Global:PSExtColors[$i.Extension.ToLower()]
            if (-not $slot) { $slot = 'Text' }
            $color = $t[$slot]
            $size  = (Format-FileSize $i.Length).PadLeft(6)
            $name  = $i.Name
        }
        if ($hidden) { $color = $t.Overlay }

        $stamp = $i.LastWriteTime.ToString('dd MMM HH:mm')
        Write-Host ("  {0}{1,6}{2}  {3}{4}{5}  {6}{7}{8}" -f
            $t.Muted, $size, $RESET,
            $t.Overlay, $stamp, $RESET,
            $color, $name, $RESET)
    }

    $dirs  = @($items | Where-Object PSIsContainer).Count
    $files = $items.Count - $dirs
    $bytes = ($items | Where-Object { -not $_.PSIsContainer } | Measure-Object Length -Sum).Sum
    Write-Host ("  {0}{1} dirs {2} files {3}{4}" -f
        $t.Frame, $dirs, $files, (Format-FileSize ([long]$bytes)), $RESET)
    Write-Host ''
}

function Get-DirectorySize {
    <#  Total size of a tree, plus the largest children.  #>
    [CmdletBinding()]
    param([Parameter(Position = 0)][string]$Path = '.', [int]$Top = 10)

    $resolved = (Resolve-Path -LiteralPath $Path).Path
    Write-Host "  scanning $resolved ..." -ForegroundColor DarkGray

    Get-ChildItem -LiteralPath $resolved -Force -ErrorAction SilentlyContinue | ForEach-Object {
        $bytes = if ($_.PSIsContainer) {
            (Get-ChildItem -LiteralPath $_.FullName -Recurse -File -Force -ErrorAction SilentlyContinue |
                Measure-Object Length -Sum).Sum
        } else { $_.Length }
        [pscustomobject]@{
            Name  = $_.Name
            Size  = Format-FileSize ([long]$bytes)
            Bytes = [long]$bytes
        }
    } | Sort-Object Bytes -Descending | Select-Object -First $Top Name, Size
}
