# ---------------------------------------------------------------------------
#  70-aliases : short names for the functions above
# ---------------------------------------------------------------------------
#  `ls`, `cat`, `rm`, `cp`, `mv` are deliberately left as the built-in aliases
#  so existing scripts keep working. Use `ll` / `la` for the pretty listing.
# ---------------------------------------------------------------------------

function Set-LocationParent      { Set-LocationUp 1 }
function Set-LocationGrandparent { Set-LocationUp 2 }
function Set-LocationUp3         { Set-LocationUp 3 }
function Set-LocationUp4         { Set-LocationUp 4 }
function Set-LocationHome        { Set-Location $HOME }
function Get-ColorfulChildItemAll { param([string]$Path = '.') Get-ColorfulChildItem -Path $Path -All }

Set-Alias -Name '..'    -Value Set-LocationParent      -Force -Option AllScope
Set-Alias -Name '...'   -Value Set-LocationGrandparent -Force -Option AllScope
Set-Alias -Name '....'  -Value Set-LocationUp3         -Force -Option AllScope
Set-Alias -Name '.....' -Value Set-LocationUp4         -Force -Option AllScope
Set-Alias -Name 'home'  -Value Set-LocationHome        -Force

Set-Alias -Name ll     -Value Get-ColorfulChildItem     -Force
Set-Alias -Name la     -Value Get-ColorfulChildItemAll  -Force
Set-Alias -Name lsd    -Value Get-DirectorySize         -Force
Set-Alias -Name j      -Value Set-FrecentLocation       -Force
Set-Alias -Name up     -Value Set-LocationUp            -Force

Set-Alias -Name mkcd   -Value New-DirectoryAndEnter     -Force
Set-Alias -Name touch  -Value New-EmptyFile             -Force
Set-Alias -Name which  -Value Get-CommandPath           -Force
Set-Alias -Name grep   -Value Search-Text               -Force
Set-Alias -Name fd     -Value Find-FileByName           -Force
Set-Alias -Name sudo   -Value Invoke-Elevated           -Force
Set-Alias -Name top    -Value Get-TopProcess            -Force
Set-Alias -Name killp  -Value Stop-ProcessByName        -Force
Set-Alias -Name hash   -Value Get-FileHashShort         -Force
Set-Alias -Name path   -Value Show-EnvironmentPath      -Force
Set-Alias -Name hist   -Value Get-HistorySearch         -Force
Set-Alias -Name myip   -Value Get-PublicIP              -Force
Set-Alias -Name uptime -Value Get-SystemUptime          -Force
Set-Alias -Name weather -Value Get-Weather              -Force

Set-Alias -Name ep     -Value Edit-Profile              -Force
Set-Alias -Name reload -Value Invoke-ProfileReload      -Force
Set-Alias -Name theme  -Value Set-PromptTheme           -Force
Set-Alias -Name colors -Value Show-Palette              -Force
Set-Alias -Name cheat  -Value Show-Cheatsheet           -Force
Set-Alias -Name sysinfo -Value Show-SystemInfo          -Force
Set-Alias -Name ff     -Value Show-SystemInfo           -Force

if ($PSProfile.GitAliases) {
    # NOTE: `gc` shadows the built-in Get-Content alias in interactive sessions.
    # Set GitAliases to false in profile.config.json if that bothers you.
    Set-Alias -Name gs    -Value Invoke-GitStatus            -Force
    Set-Alias -Name ga    -Value Invoke-GitAdd               -Force
    Set-Alias -Name gc    -Value Invoke-GitCommit            -Force -Option AllScope
    Set-Alias -Name gca   -Value Invoke-GitCommitAll         -Force
    Set-Alias -Name gd    -Value Invoke-GitDiff              -Force
    Set-Alias -Name gds   -Value Invoke-GitDiffStaged        -Force
    Set-Alias -Name gb    -Value Invoke-GitBranch            -Force
    Set-Alias -Name gco   -Value Invoke-GitCheckout          -Force
    # gpull/gpush rather than gpl/gps: `gps` is a protected built-in alias
    # for Get-Process and cannot be reassigned.
    Set-Alias -Name gpull -Value Invoke-GitPull              -Force
    Set-Alias -Name gpush -Value Invoke-GitPush              -Force
    Set-Alias -Name gf    -Value Invoke-GitFetch             -Force
    Set-Alias -Name glog  -Value Invoke-GitLogGraph          -Force
    Set-Alias -Name gundo -Value Invoke-GitUndo              -Force
    Set-Alias -Name ginfo -Value Get-GitRepositoryOverview   -Force
}
