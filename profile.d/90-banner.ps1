# ---------------------------------------------------------------------------
#  90-banner : startup splash, system info, cheatsheet
# ---------------------------------------------------------------------------

$Global:PSLogo = @(
    '██████╗ ██╗    ██╗███████╗██╗  ██╗'
    '██╔══██╗██║    ██║██╔════╝██║  ██║'
    '██████╔╝██║ █╗ ██║███████╗███████║'
    '██╔═══╝ ██║███╗██║╚════██║██╔══██║'
    '██║     ╚███╔███╔╝███████║██║  ██║'
    '╚═╝      ╚══╝╚══╝ ╚══════╝╚═╝  ╚═╝'
)

$Global:PSTips = @(
    'j <term> jumps to any directory you have visited before'
    'theme <name> restyles everything; add -Persist to keep it'
    'll gives you a colourised listing, la includes hidden files'
    'Alt+s prefixes the current line with sudo'
    'Ctrl+Shift+C copies the whole input buffer without running it'
    'grep <pattern> searches file contents recursively'
    'up 3 walks three directories up'
    'ginfo summarises the repository you are standing in'
    'cheat lists every command this profile adds'
    'Alt+Enter adds a newline instead of submitting the command'
)

function Show-Banner {
    <#  Compact startup splash. Deliberately avoids WMI so it stays fast.  #>
    [CmdletBinding()]
    param()

    $t = $PSTheme
    $from = $t.Hex.GradFrom
    $to   = $t.Hex.GradTo

    Write-Host ''
    for ($i = 0; $i -lt $PSLogo.Count; $i++) {
        # Shift the gradient per row so the sweep reads diagonally.
        $shift = $i / [double]($PSLogo.Count * 2)
        $a = Get-BlendedHex -From $from -To $to -T $shift
        $b = Get-BlendedHex -From $from -To $to -T ([Math]::Min(1.0, $shift + 0.6))
        Write-Host ('   ' + (Get-GradientString -Text $PSLogo[$i] -From $a -To $b))
    }

    $bar = [string]$Global:PSGlyph.Dash * 34
    Write-Host ("   {0}{1}{2}" -f $t.Frame, $bar, $RESET)

    $meta = @(
        "$($env:USERNAME)@$($env:COMPUTERNAME.ToLower())"
        "PS $($PSVersionTable.PSVersion)"
        (Get-Date -Format 'ddd dd MMM  HH:mm')
    )
    Write-Host ("   {0}{1} {2}{3}" -f $t.Muted, $Global:PSGlyph.Bullet, ($meta -join "  $($Global:PSGlyph.Bullet) "), $RESET)

    $tip = $PSTips | Get-Random
    Write-Host ("   {0}{1} {2}{3}" -f $t.Overlay, $Global:PSGlyph.Bullet, $tip, $RESET)

    if ($PSProfile.LoadTimeMs) {
        Write-Host ("   {0}{1} ready in {2}ms{3}" -f $t.Frame, $Global:PSGlyph.Bullet, $PSProfile.LoadTimeMs, $RESET)
    }
    Write-Host ''
}

function Show-SystemInfo {
    <#
        .SYNOPSIS
        Neofetch-style system summary next to the logo.
    #>
    [CmdletBinding()]
    param()

    $t = $PSTheme
    $os   = Get-CimInstance Win32_OperatingSystem
    $cpu  = Get-CimInstance Win32_Processor | Select-Object -First 1
    $gpu  = Get-CimInstance Win32_VideoController | Select-Object -First 1
    $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"

    $span = (Get-Date) - $os.LastBootUpTime
    $ramUsed  = ($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) * 1KB
    $ramTotal = $os.TotalVisibleMemorySize * 1KB

    $terminal = if ($env:WT_SESSION) { 'Windows Terminal' }
                elseif ($env:TERM_PROGRAM) { $env:TERM_PROGRAM }
                else { 'Console Host' }

    $rows = [ordered]@{
        'os'       = "$($os.Caption.Replace('Microsoft ','')) $($os.OSArchitecture)"
        'build'    = $os.BuildNumber
        'host'     = "$($env:USERNAME)@$($env:COMPUTERNAME.ToLower())"
        'shell'    = "PowerShell $($PSVersionTable.PSVersion)"
        'terminal' = $terminal
        'uptime'   = '{0}d {1}h {2}m' -f $span.Days, $span.Hours, $span.Minutes
        'cpu'      = "$($cpu.Name.Trim()) ($($cpu.NumberOfLogicalProcessors) threads)"
        'gpu'      = $gpu.Name
        'memory'   = '{0} / {1}' -f (Format-FileSize ([long]$ramUsed)), (Format-FileSize ([long]$ramTotal))
        'disk c:'  = '{0} free of {1}' -f (Format-FileSize $disk.FreeSpace), (Format-FileSize $disk.Size)
        'theme'    = $PSProfile.Theme
    }

    Write-Host ''
    $logoLines = @($PSLogo) + @('', '')
    $entries = @($rows.GetEnumerator())
    $max = [Math]::Max($logoLines.Count, $entries.Count)

    for ($i = 0; $i -lt $max; $i++) {
        $logo = if ($i -lt $logoLines.Count) { $logoLines[$i] } else { '' }

        $left = if ($logo) {
            $shift = $i / [double]($PSLogo.Count * 2)
            $a = Get-BlendedHex -From $t.Hex.GradFrom -To $t.Hex.GradTo -T $shift
            $b = Get-BlendedHex -From $t.Hex.GradFrom -To $t.Hex.GradTo -T ([Math]::Min(1.0, $shift + 0.6))
            Get-GradientString -Text $logo.PadRight(34) -From $a -To $b
        } else {
            ' ' * 34
        }

        $right = if ($i -lt $entries.Count) {
            "   {0}{1,-9}{2} {3}{4}{5}" -f
                $t.Accent, $entries[$i].Key, $t.Frame, $t.Text, $entries[$i].Value, $RESET
        } else { '' }

        Write-Host ('  ' + $left + $right)
    }

    # Palette strip, the way neofetch signs off.
    $strip = ''
    foreach ($slot in 'User', 'Path', 'Git', 'Ok', 'Warn', 'Err', 'Info', 'Accent') {
        $strip += (Get-Bg $t.Hex[$slot]) + '   ' + $RESET
    }
    Write-Host ''
    Write-Host ('  ' + $strip)
    Write-Host ''
}

function Show-Cheatsheet {
    <#
        .SYNOPSIS
        Every command and binding this profile adds, grouped by topic.
    #>
    [CmdletBinding()]
    param()

    $t = $PSTheme

    # Nested ordered dictionaries rather than arrays of pairs: newline-separated
    # @(...) literals unroll into the parent array, which silently flattens
    # command/description pairs into a single list.
    $sections = [ordered]@{
        'navigation' = [ordered]@{
            'j <term>'        = 'jump to a previously visited directory'
            'j -List <term>'  = 'show jump candidates instead of jumping'
            'up [n]'          = 'go up n directories (default 1)'
            '.. ... ....'     = 'go up 1 / 2 / 3 directories'
            'home'            = 'go to the user profile directory'
            'mkcd <path>'     = 'create a directory tree and enter it'
        }
        'listing' = [ordered]@{
            'll [path]'       = 'colourised listing, directories first'
            'la [path]'       = 'same, including hidden entries'
            'lsd [path]'      = 'largest children by total size'
            'fd <name>'       = 'find files by name, recursively'
            'grep <pattern>'  = 'search file contents, recursively'
            'which <cmd>'     = 'resolve a command to its real path'
        }
        'git' = [ordered]@{
            'gs / ga'         = 'status --short --branch / add'
            'gc <msg>'        = 'commit with a message'
            'gca <msg>'       = 'stage everything then commit'
            'gd / gds'        = 'diff working tree / staged'
            'gb / gco'        = 'branch / checkout'
            'gpull / gpush'   = 'pull --rebase --autostash / push'
            'gf'              = 'fetch --all --prune'
            'glog [n]'        = 'compact commit graph'
            'gundo'           = 'soft-reset the last commit'
            'ginfo'           = 'summarise the current repository'
        }
        'system' = [ordered]@{
            'sysinfo, ff'     = 'neofetch-style system summary'
            'top [-By CPU]'   = 'heaviest processes'
            'killp <name>'    = 'kill processes by name'
            'uptime'          = 'time since last boot'
            'path'            = 'PATH entries, missing ones flagged'
            'myip'            = 'public IP and geolocation'
            'weather [loc]'   = 'forecast from wttr.in'
            'hash <file>'     = 'file checksum (SHA256 by default)'
            'sudo <cmd>'      = 'rerun elevated'
        }
        'profile' = [ordered]@{
            'theme [name]'    = 'list or apply a colour palette (-Persist)'
            'colors'          = 'preview every slot of the active theme'
            'cheat'           = 'show this cheatsheet'
            'ep'              = 'open the profile folder in your editor'
            'reload'          = 're-source the profile in place'
            'Set-ProfileOption'       = 'change a setting (-Persist to keep it)'
            'Show-ProfileOption'      = 'list current settings'
            'Test-Glyph'              = 'check font coverage for prompt glyphs'
            'Measure-ProfileStartup'  = 'benchmark cold start'
            'Install-ProfileExtras'   = 'optional modules and fonts'
        }
        'shortcuts' = [ordered]@{
            'Tab'              = 'menu completion'
            'Up / Down'        = 'prefix-aware history search'
            'Ctrl+Left/Right'  = 'move by word'
            'Ctrl+W / Ctrl+U'  = 'delete word back / line back'
            'Alt+Enter'        = 'newline without submitting'
            'Alt+S'            = 'prefix the line with sudo'
            'Ctrl+Shift+C'     = 'copy the input buffer'
        }
    }

    # GetEnumerator rather than .Keys: on a dictionary, $d.Keys resolves to an
    # entry literally named "keys" if one exists, silently shadowing the property.
    Write-Host ''
    foreach ($section in $sections.GetEnumerator()) {
        Write-Host ("  {0}{1}{2}{3}" -f $BOLD, $t.Accent, $section.Key, $RESET)
        foreach ($row in $section.Value.GetEnumerator()) {
            Write-Host ("    {0}{1,-24}{2} {3}{4}{5}" -f
                $t.Info, $row.Key, $RESET, $t.Muted, $row.Value, $RESET)
        }
        Write-Host ''
    }
}
