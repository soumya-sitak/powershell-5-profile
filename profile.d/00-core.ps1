# ---------------------------------------------------------------------------
#  00-core : ANSI colour primitives, host capability detection (minimal)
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
            if ($arg -match '^-(f|fi|fil|file|c|co|com|comm|comma|comman|command|e|ec|enc|enco|encod|encod|encod)$') {
                return $false
            }
        }
        return $true
    } catch { return $false }
}