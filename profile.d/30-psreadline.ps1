# ---------------------------------------------------------------------------
#  30-psreadline : syntax colours, history behaviour, key bindings
# ---------------------------------------------------------------------------
#  Every option is feature-detected: PSReadLine 2.0 (which ships with Windows
#  PowerShell 5.1) lacks predictive IntelliSense, so those calls are skipped
#  rather than throwing on startup.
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
    <#  Re-colour PSReadLine from the active palette.  #>
    if (-not (Get-Module PSReadLine)) { return }
    $h = $PSTheme.Hex

    $colors = @{
        Command            = $h.Info
        Parameter          = $h.Muted
        Operator           = $h.Accent
        Variable           = $h.User
        String             = $h.Ok
        Number             = $h.Accent
        Type               = $h.Warn
        Comment            = $h.Overlay
        Keyword            = $h.User
        Member             = $h.Path
        Error              = $h.Err
        ContinuationPrompt = $h.Frame
        Emphasis           = $h.Accent
        Default            = $h.Text
        Selection          = "$(Get-Bg $h.Surface)$(Get-Fg $h.Text)"
    }
    # Prediction colours only exist once predictions do (PSReadLine 2.1+).
    if ($PSReadLineVersion -ge [version]'2.1.0') {
        $colors['InlinePrediction'] = "$(Get-Fg $h.Overlay)$ITALIC"
    }
    if ($PSReadLineVersion -ge [version]'2.2.0') {
        $colors['ListPrediction']         = $h.Accent
        $colors['ListPredictionSelected'] = "$(Get-Bg $h.Surface)$(Get-Fg $h.Text)"
    }

    try { Set-PSReadLineOption -Colors $colors } catch { }

    try {
        Set-PSReadLineOption -ContinuationPrompt ("$(Get-Fg $h.Frame)  $($Global:PSGlyph.Dash)$($Global:PSGlyph.Arrow) $RESET")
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

    # Predictive IntelliSense: PSReadLine 2.1+ only.
    if (Test-RlParameter 'PredictionSource') {
        try   { Set-PSReadLineOption -PredictionSource HistoryAndPlugin }
        catch { Set-PSReadLineOption -PredictionSource History }
    }
    if (Test-RlParameter 'PredictionViewStyle') {
        try { Set-PSReadLineOption -PredictionViewStyle ListView } catch { }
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
    Set-PSReadLineKeyHandler -Key F7             -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key 'Ctrl+Spacebar' -Function MenuComplete

    # Surround selection (or the word at point) with quotes/brackets.
    Set-PSReadLineKeyHandler -Chord '"' -BriefDescription SmartQuote -ScriptBlock {
        param($key, $arg)
        $start = $null; $length = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetSelectionState([ref]$start, [ref]$length)
        $line = $null; $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
        if ($start -ne -1) {
            $text = $line.Substring($start, $length)
            [Microsoft.PowerShell.PSConsoleReadLine]::Replace($start, $length, '"' + $text + '"')
            return
        }
        [Microsoft.PowerShell.PSConsoleReadLine]::Insert('""')
        [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($cursor + 1)
    }

    # Ctrl+Shift+C copies the whole buffer without executing it.
    Set-PSReadLineKeyHandler -Chord 'Ctrl+Shift+c' -BriefDescription CopyBuffer -ScriptBlock {
        $line = $null; $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
        if ($line) { Set-Clipboard -Value $line }
    }

    # Alt+Enter inserts a newline instead of submitting.
    Set-PSReadLineKeyHandler -Chord 'Alt+Enter' -Function AddLine

    # Ctrl+B prefixes the current line so it runs elevated.
    Set-PSReadLineKeyHandler -Chord 'Alt+s' -BriefDescription PrefixSudo -ScriptBlock {
        [Microsoft.PowerShell.PSConsoleReadLine]::BeginningOfLine()
        [Microsoft.PowerShell.PSConsoleReadLine]::Insert('sudo ')
    }
}
