# ---------------------------------------------------------------------------
#  10-theme : single fixed palette (the only theme this profile ships with)
# ---------------------------------------------------------------------------
#  Kept on purpose: the prompt and the colourised grep/lsing read these slots.
#  We deliberately do NOT ship a theme switcher. If you want colour, edit the
#  hex values below and reload.
# ---------------------------------------------------------------------------

$Global:PSTheme = @{
    Hex = @{
        Path  = '#cccccc'
        Git   = '#a0a0a0'
        Ok    = '#cccccc'
        Err   = '#cccccc'
        Muted = '#808080'
        Time  = '#808080'
    }
}

# Pre-resolve the ANSI sequences the prompt actually uses.
$Global:PSTheme['Path']  = Get-Fg $PSTheme.Hex.Path
$Global:PSTheme['Git']   = Get-Fg $PSTheme.Hex.Git
$Global:PSTheme['Ok']    = Get-Fg $PSTheme.Hex.Ok
$Global:PSTheme['Err']   = Get-Fg $PSTheme.Hex.Err
$Global:PSTheme['Muted'] = Get-Fg $PSTheme.Hex.Muted
$Global:PSTheme['Time']  = Get-Fg $PSTheme.Hex.Time

function Set-PromptTheme {
    <#  Re-apply the fixed palette. Kept for the loader's activation block.  #>
    [CmdletBinding()]
    param()
    Set-ReadLineTheme
}

function Show-Palette {
    [CmdletBinding()]
    param()
    Write-Host ''
    Write-Host '  Active palette' -ForegroundColor Cyan
    Write-Host ''
    foreach ($slot in ($PSTheme.Hex.Keys | Sort-Object)) {
        Write-Host ("   {0,-12} {1}" -f $slot, $PSTheme.Hex[$slot])
    }
    Write-Host ''
}
