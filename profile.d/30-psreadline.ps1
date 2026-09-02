# ---------------------------------------------------------------------------
#  30-psreadline : minimal syntax colours, history, key bindings
# ---------------------------------------------------------------------------

if (-not (Get-Module PSReadLine)) {
    Import-Module PSReadLine -ErrorAction SilentlyContinue
}

$Global:PSReadLineVersion = (Get-Module PSReadLine).Version
$script:RlParams = if (Get-Command Set-PSReadLineOption -ErrorAction SilentlyContinue) {
    (Get-Command Set-PSReadLineOption).Parameters
} else { @{} }

function Test-RlParameter {
    param([string]$Name)
    $script:RlParams.ContainsKey($Name)
}

function Set-ReadLineTheme {
    if (-not (Get-Module PSReadLine)) { return }
    # The trimmed palette exposes only Path / Git / Ok / Err / Muted / Time.
    # PSReadLine wants a colour for every token, so resolve everything to one
    # of the slots we actually have. Plain monochrome — that is the point.
    $fg     = (Get-Fg $PSTheme.Hex.Path)
    $dim    = (Get-Fg $PSTheme.Hex.Muted)
    $bgSel  = (Get-Bg '#2d2d2d')

    $colors = @{
        Command            = $fg
        Parameter          = $dim
        Operator           = $fg
        Variable           = $fg
        String             = $fg
        Number             = $fg
        Type               = $dim
        Comment            = $dim
        Keyword            = $fg
        Member             = $fg
        Error              = (Get-Fg $PSTheme.Hex.Err)
        ContinuationPrompt = $dim
        Emphasis           = $fg
        Default            = $fg
        Selection          = "$bgSel$fg"
    }
    try { Set-PSReadLineOption -Colors $colors } catch { }

    try {
        Set-PSReadLineOption -ContinuationPrompt ("$dim> $RESET")
    } catch { }
}

if (Get-Module PSReadLine) {

    Set-PSReadLineOption -EditMode Windows
    Set-PSReadLineOption -BellStyle None
    Set-PSReadLineOption -HistoryNoDuplicates
    Set-PSReadLineOption -HistorySearchCursorMovesToEnd
    Set-PSReadLineOption -MaximumHistoryCount 20000
    Set-PSReadLineOption -ShowToolTips

    # Never persist anything that looks like a credential.
    Set-PSReadLineOption -AddToHistoryHandler {
        param($line)
        if ($line -match '(?i)(password|passwd|secret|token|apikey|api_key|-key\b|credential|connectionstring)') {
            return $false
        }
        if ($line.Length -lt 3) { return $false }
        return $true
    }

    # Disable predictive IntelliSense
    if (Test-RlParameter 'PredictionSource') {
        try { Set-PSReadLineOption -PredictionSource None } catch { }
    }

    # --- key bindings ------------------------------------------------------
    Set-PSReadLineKeyHandler -Key Tab            -Function MenuComplete
    Set-PSReadLineKeyHandler -Key UpArrow        -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow      -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key RightArrow     -Function ForwardWord
    Set-PSReadLineKeyHandler -Key Ctrl+RightArrow -Function NextWord
    Set-PSReadLineKeyHandler -Key Ctrl+LeftArrow  -Function BackwardWord
    Set-PSReadLineKeyHandler -Key Ctrl+w         -Function BackwardKillWord
    Set-PSReadLineKeyHandler -Key Ctrl+u         -Function BackwardDeleteLine
    Set-PSReadLineKeyHandler -Key Ctrl+k         -Function ForwardDeleteLine
    Set-PSReadLineKeyHandler -Key Alt+d          -Function KillWord
    Set-PSReadLineKeyHandler -Key Ctrl+z         -Function Undo
    Set-PSReadLineKeyHandler -Key Ctrl+y         -Function Redo

    # Alt+Enter inserts a newline instead of submitting.
    Set-PSReadLineKeyHandler -Chord 'Alt+Enter' -Function AddLine

    # Ctrl+Shift+C copies the whole buffer without executing it.
    Set-PSReadLineKeyHandler -Chord 'Ctrl+Shift+c' -BriefDescription CopyBuffer -ScriptBlock {
        $line = $null; $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
        if ($line) { Set-Clipboard -Value $line }
    }
}