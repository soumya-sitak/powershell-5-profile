# ---------------------------------------------------------------------------
#  10-theme : colour palettes + live theme switching
# ---------------------------------------------------------------------------
#  Every palette exposes the same semantic slots so the prompt, PSReadLine and
#  the directory listing all restyle themselves when the theme changes.
# ---------------------------------------------------------------------------

$Global:PSPalettes = [ordered]@{

    'catppuccin-mocha' = @{
        Base = '#1e1e2e'; Surface = '#313244'; Overlay = '#6c7086'
        Text = '#cdd6f4'; Muted   = '#9399b2'; Frame   = '#585b70'
        User = '#cba6f7'; Path    = '#89b4fa'; Git     = '#a6e3a1'
        Ok   = '#a6e3a1'; Warn    = '#f9e2af'; Err     = '#f38ba8'
        Info = '#94e2d5'; Time    = '#b4befe'; Accent  = '#f5c2e7'
        Dir  = '#89b4fa'; Exe     = '#a6e3a1'; Archive = '#f38ba8'
        Code = '#f9e2af'; Media   = '#f5c2e7'; Doc     = '#94e2d5'
        GradFrom = '#89b4fa'; GradTo = '#f5c2e7'
    }

    'tokyo-night' = @{
        Base = '#1a1b26'; Surface = '#24283b'; Overlay = '#565f89'
        Text = '#c0caf5'; Muted   = '#787c99'; Frame   = '#3b4261'
        User = '#bb9af7'; Path    = '#7aa2f7'; Git     = '#9ece6a'
        Ok   = '#9ece6a'; Warn    = '#e0af68'; Err     = '#f7768e'
        Info = '#7dcfff'; Time    = '#9aa5ce'; Accent  = '#ff9e64'
        Dir  = '#7aa2f7'; Exe     = '#9ece6a'; Archive = '#f7768e'
        Code = '#e0af68'; Media   = '#bb9af7'; Doc     = '#7dcfff'
        GradFrom = '#7aa2f7'; GradTo = '#bb9af7'
    }

    'dracula' = @{
        Base = '#282a36'; Surface = '#44475a'; Overlay = '#6272a4'
        Text = '#f8f8f2'; Muted   = '#9ca3c0'; Frame   = '#6272a4'
        User = '#bd93f9'; Path    = '#8be9fd'; Git     = '#50fa7b'
        Ok   = '#50fa7b'; Warn    = '#f1fa8c'; Err     = '#ff5555'
        Info = '#8be9fd'; Time    = '#ffb86c'; Accent  = '#ff79c6'
        Dir  = '#8be9fd'; Exe     = '#50fa7b'; Archive = '#ff5555'
        Code = '#f1fa8c'; Media   = '#ff79c6'; Doc     = '#bd93f9'
        GradFrom = '#ff79c6'; GradTo = '#8be9fd'
    }

    'nord' = @{
        Base = '#2e3440'; Surface = '#3b4252'; Overlay = '#4c566a'
        Text = '#eceff4'; Muted   = '#7b88a1'; Frame   = '#4c566a'
        User = '#b48ead'; Path    = '#88c0d0'; Git     = '#a3be8c'
        Ok   = '#a3be8c'; Warn    = '#ebcb8b'; Err     = '#bf616a'
        Info = '#81a1c1'; Time    = '#8fbcbb'; Accent  = '#d08770'
        Dir  = '#88c0d0'; Exe     = '#a3be8c'; Archive = '#bf616a'
        Code = '#ebcb8b'; Media   = '#b48ead'; Doc     = '#81a1c1'
        GradFrom = '#88c0d0'; GradTo = '#b48ead'
    }

    'gruvbox-dark' = @{
        Base = '#282828'; Surface = '#3c3836'; Overlay = '#665c54'
        Text = '#ebdbb2'; Muted   = '#a89984'; Frame   = '#504945'
        User = '#d3869b'; Path    = '#83a598'; Git     = '#b8bb26'
        Ok   = '#b8bb26'; Warn    = '#fabd2f'; Err     = '#fb4934'
        Info = '#8ec07c'; Time    = '#d5c4a1'; Accent  = '#fe8019'
        Dir  = '#83a598'; Exe     = '#b8bb26'; Archive = '#fb4934'
        Code = '#fabd2f'; Media   = '#d3869b'; Doc     = '#8ec07c'
        GradFrom = '#fe8019'; GradTo = '#b8bb26'
    }

    'rose-pine' = @{
        Base = '#191724'; Surface = '#1f1d2e'; Overlay = '#26233a'
        Text = '#e0def4'; Muted   = '#908caa'; Frame   = '#403d52'
        User = '#c4a7e7'; Path    = '#9ccfd8'; Git     = '#31748f'
        Ok   = '#9ccfd8'; Warn    = '#f6c177'; Err     = '#eb6f92'
        Info = '#31748f'; Time    = '#908caa'; Accent  = '#ebbcba'
        Dir  = '#9ccfd8'; Exe     = '#31748f'; Archive = '#eb6f92'
        Code = '#f6c177'; Media   = '#c4a7e7'; Doc     = '#ebbcba'
        GradFrom = '#eb6f92'; GradTo = '#9ccfd8'
    }

    'everforest' = @{
        Base = '#2d353b'; Surface = '#343f44'; Overlay = '#4f585e'
        Text = '#d3c6aa'; Muted   = '#859289'; Frame   = '#475258'
        User = '#d699b6'; Path    = '#7fbbb3'; Git     = '#a7c080'
        Ok   = '#a7c080'; Warn    = '#dbbc7f'; Err     = '#e67e80'
        Info = '#83c092'; Time    = '#9da9a0'; Accent  = '#e69875'
        Dir  = '#7fbbb3'; Exe     = '#a7c080'; Archive = '#e67e80'
        Code = '#dbbc7f'; Media   = '#d699b6'; Doc     = '#83c092'
        GradFrom = '#a7c080'; GradTo = '#7fbbb3'
    }

    'synthwave' = @{
        Base = '#241b2f'; Surface = '#34294f'; Overlay = '#495495'
        Text = '#f8f8f2'; Muted   = '#8b8ba7'; Frame   = '#614d85'
        User = '#ff7edb'; Path    = '#36f9f6'; Git     = '#72f1b8'
        Ok   = '#72f1b8'; Warn    = '#fede5d'; Err     = '#fe4450'
        Info = '#36f9f6'; Time    = '#b6b1b1'; Accent  = '#ff8b39'
        Dir  = '#36f9f6'; Exe     = '#72f1b8'; Archive = '#fe4450'
        Code = '#fede5d'; Media   = '#ff7edb'; Doc     = '#36f9f6'
        GradFrom = '#ff7edb'; GradTo = '#36f9f6'
    }
}

function Set-PromptTheme {
    <#
        .SYNOPSIS
        Apply a colour palette to the prompt, PSReadLine and listings.

        .PARAMETER Name
        Palette name. Tab-completes.

        .PARAMETER Persist
        Also write the choice to profile.config.json so it survives restarts.

        .EXAMPLE
        Set-PromptTheme tokyo-night -Persist
    #>
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)][string]$Name,
        [switch]$Persist
    )

    if (-not $Name) {
        Write-Host ''
        Write-Host "  Available themes" -ForegroundColor Cyan
        foreach ($k in $PSPalettes.Keys) {
            $p = $PSPalettes[$k]
            $marker = if ($k -eq $PSProfile.Theme) { '*' } else { ' ' }
            $swatch = ''
            foreach ($slot in 'User', 'Path', 'Git', 'Warn', 'Err', 'Info') {
                $swatch += (Get-Bg $p[$slot]) + '  '
            }
            Write-Host ("   {0} {1,-18} {2}{3}" -f $marker, $k, $swatch, $RESET)
        }
        Write-Host ''
        return
    }

    if (-not $PSPalettes.Contains($Name)) {
        Write-Host "  Unknown theme '$Name'. Run Set-PromptTheme with no arguments to list them." -ForegroundColor Red
        return
    }

    $p = $PSPalettes[$Name]
    $PSProfile.Theme = $Name

    # Pre-compute escape sequences once so the prompt does zero colour maths.
    $t = @{ Hex = $p }
    foreach ($slot in $p.Keys) { $t[$slot] = Get-Fg $p[$slot] }
    $Global:PSTheme = $t

    Set-ReadLineTheme
    if ($Persist) { Save-ProfileConfig }
}

Register-ArgumentCompleter -CommandName Set-PromptTheme -ParameterName Name -ScriptBlock {
    param($cmd, $param, $word)
    $PSPalettes.Keys | Where-Object { $_ -like "$word*" } |
        ForEach-Object { [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_) }
}

function Show-Palette {
    <#  Preview every slot of the active theme.  #>
    [CmdletBinding()]
    param()
    Write-Host ''
    Write-Host "  Theme: $($PSProfile.Theme)" -ForegroundColor Cyan
    Write-Host ''
    $hex = $PSTheme.Hex
    foreach ($slot in ($hex.Keys | Sort-Object)) {
        $sw = (Get-Bg $hex[$slot]) + '      ' + $RESET
        Write-Host ("   {0} {1}{2,-10}{3} {4}" -f $sw, (Get-Fg $hex[$slot]), $slot, $RESET, $hex[$slot])
    }
    Write-Host ''
}
