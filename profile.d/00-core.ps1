# ---------------------------------------------------------------------------
#  00-core : ANSI colour primitives, glyph sets, host capability detection
# ---------------------------------------------------------------------------

# Windows PowerShell 5.1 has no `e escape, so keep a literal ESC around.
$Global:PSEsc = [char]27
$Global:PSAnsiRegex = [regex]'\x1b\[[0-9;]*[a-zA-Z]'

$Global:RESET     = "$PSEsc[0m"
$Global:BOLD      = "$PSEsc[1m"
$Global:DIM       = "$PSEsc[2m"
$Global:ITALIC    = "$PSEsc[3m"
$Global:UNDERLINE = "$PSEsc[4m"

function ConvertTo-Rgb {
    <#  '#89b4fa' -> @(137,180,250)  #>
    param([Parameter(Mandatory)][string]$Hex)
    $h = $Hex.TrimStart('#')
    ,@(
        [Convert]::ToInt32($h.Substring(0, 2), 16)
        [Convert]::ToInt32($h.Substring(2, 2), 16)
        [Convert]::ToInt32($h.Substring(4, 2), 16)
    )
}

function Get-Fg {
    param([Parameter(Mandatory)][string]$Hex)
    $c = ConvertTo-Rgb $Hex
    "$PSEsc[38;2;$($c[0]);$($c[1]);$($c[2])m"
}

function Get-Bg {
    param([Parameter(Mandatory)][string]$Hex)
    $c = ConvertTo-Rgb $Hex
    "$PSEsc[48;2;$($c[0]);$($c[1]);$($c[2])m"
}

function Get-VisibleLength {
    <#  Length of a string ignoring ANSI escape sequences.  #>
    param([string]$Text)
    if (-not $Text) { return 0 }
    $PSAnsiRegex.Replace($Text, '').Length
}

function Get-ConsoleWidth {
    try {
        $w = $Host.UI.RawUI.WindowSize.Width
        if ($w -gt 0) { return $w }
    } catch { }
    120
}

function Get-BlendedHex {
    <#  Linear interpolation between two hex colours; $T in 0..1.  #>
    param(
        [Parameter(Mandatory)][string]$From,
        [Parameter(Mandatory)][string]$To,
        [Parameter(Mandatory)][double]$T
    )
    $a = ConvertTo-Rgb $From
    $b = ConvertTo-Rgb $To
    $r = [int][Math]::Round($a[0] + ($b[0] - $a[0]) * $T)
    $g = [int][Math]::Round($a[1] + ($b[1] - $a[1]) * $T)
    $bl = [int][Math]::Round($a[2] + ($b[2] - $a[2]) * $T)
    '#{0:x2}{1:x2}{2:x2}' -f $r, $g, $bl
}

function Get-GradientString {
    <#
        .SYNOPSIS
        Build a string whose characters fade from one colour to another.
    #>
    param(
        [Parameter(Mandatory)][string]$Text,
        [string]$From = '#89b4fa',
        [string]$To   = '#f5c2e7'
    )
    $sb = [System.Text.StringBuilder]::new()
    $n = [Math]::Max($Text.Length - 1, 1)
    for ($i = 0; $i -lt $Text.Length; $i++) {
        $hex = Get-BlendedHex -From $From -To $To -T ($i / $n)
        [void]$sb.Append((Get-Fg $hex)).Append($Text[$i])
    }
    [void]$sb.Append($RESET)
    $sb.ToString()
}

function Write-Gradient {
    <#
        .SYNOPSIS
        Print text with a smooth left-to-right colour gradient.

        .EXAMPLE
        Write-Gradient 'hello world' -From '#f38ba8' -To '#89b4fa'
    #>
    param(
        [Parameter(Mandatory, ValueFromPipeline)][string]$Text,
        [string]$From = '#89b4fa',
        [string]$To   = '#f5c2e7',
        [switch]$NoNewline
    )
    process {
        Write-Host (Get-GradientString -Text $Text -From $From -To $To) -NoNewline:$NoNewline
    }
}

function Test-InteractiveShell {
    <#
        .SYNOPSIS
        True when this session will drop the user at a prompt.

        .DESCRIPTION
        Keeps the banner and convenience defaults out of `powershell -File` and
        `-Command`, which would otherwise corrupt scripted callers. -NoExit wins
        over both, because editor terminals (Cursor, VS Code) start themselves
        with `-NoExit -Command <setup>` and are still a REPL afterwards.
    #>
    try {
        if ($Host.Name -eq 'Default Host') { return $false }
        if (-not [Environment]::UserInteractive) { return $false }

        $cmdArgs = [Environment]::GetCommandLineArgs()
        foreach ($arg in $cmdArgs) {
            if ($arg -match '^-(noe|noex|noexi|noexit)$') { return $true }
        }
        foreach ($arg in $cmdArgs) {
            if ($arg -match '^-(f|fi|fil|file|c|co|com|comm|comma|comman|command|e|ec|enc|enco|encod|encode|encoded|encodedc|encodedco|encodedcom|encodedcomm|encodedcomma|encodedcomman|encodedcommand)$') {
                return $false
            }
        }
        return $true
    } catch { return $false }
}

# --- Glyphs ----------------------------------------------------------------
# Default set sticks to characters present in Cascadia Code / JetBrains Mono.
# Nerd Font set is opt-in via $PSProfile.NerdFont (needs a patched font).

$Global:PSGlyphSets = @{
    standard = @{
        TopLeft    = [char]0x256D  # BOX DRAWINGS LIGHT ARC DOWN AND RIGHT
        BottomLeft = [char]0x2570  # BOX DRAWINGS LIGHT ARC UP AND RIGHT
        Dash       = [char]0x2500  # BOX DRAWINGS LIGHT HORIZONTAL
        Arrow      = [char]0x276F  # HEAVY RIGHT-POINTING ANGLE QUOTATION MARK
        Separator  = [char]0x00B7  # MIDDLE DOT
        Branch     = [char]0x25CF  # BLACK CIRCLE
        Folder     = [char]0x25B8  # BLACK RIGHT-POINTING SMALL TRIANGLE
        Ok         = [char]0x2713  # CHECK MARK
        Fail       = [char]0x2717  # BALLOT X
        Ahead      = [char]0x2191  # UPWARDS ARROW
        Behind     = [char]0x2193  # DOWNWARDS ARROW
        Staged     = '+'
        Modified   = '~'
        Untracked  = '?'
        Conflict   = '!'
        Stash      = '$'
        Admin      = [char]0x2605  # BLACK STAR
        Clock      = [char]0x25CB  # WHITE CIRCLE
        Timer      = [char]0x00BB  # RIGHT-POINTING DOUBLE ANGLE QUOTE
        Bullet     = [char]0x25AA  # BLACK SMALL SQUARE
        Ellipsis   = [char]0x2026  # HORIZONTAL ELLIPSIS
    }
    nerd = @{
        TopLeft    = [char]0x256D
        BottomLeft = [char]0x2570
        Dash       = [char]0x2500
        Arrow      = [char]0xE0B0  # powerline right arrow
        Separator  = [char]0xE0B1
        Branch     = [char]0xE0A0  # branch glyph
        Folder     = [char]0xF07C
        Ok         = [char]0xF00C
        Fail       = [char]0xF00D
        Ahead      = [char]0xF062
        Behind     = [char]0xF063
        Staged     = [char]0xF067
        Modified   = [char]0xF040
        Untracked  = [char]0xF128
        Conflict   = [char]0xF071
        Stash      = [char]0xF01C
        Admin      = [char]0xF0E7
        Clock      = [char]0xF017
        Timer      = [char]0xF253
        Bullet     = [char]0xE0B1
        Ellipsis   = [char]0x2026
    }
}

function Sync-Glyphs {
    $key = if ($PSProfile.NerdFont) { 'nerd' } else { 'standard' }
    $Global:PSGlyph = $PSGlyphSets[$key]
}
