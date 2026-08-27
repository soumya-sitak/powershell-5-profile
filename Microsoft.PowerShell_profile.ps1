#Requires -Version 5.1
<#
    ===========================================================================
     PowerShell profile
     ---------------------------------------------------------------------
     Loader only. The interesting parts live in .\profile.d\*.ps1 and are
     dot-sourced in filename order:

        00-core          ANSI colour primitives, glyphs, host detection
        10-theme         colour palettes + live theme switching
        20-prompt        two-line git-aware prompt
        30-psreadline    syntax colours, history, key bindings
        40-navigation    frecency directory jumping, colourised listings
        50-utils         everyday helper commands
        60-git           short git wrappers
        70-aliases       short names
        80-integrations  PATH wiring, toolchains, secrets
        90-banner        splash, sysinfo, cheatsheet

     Settings live in profile.config.json (created on first save).
     Secrets live in profile.secrets.ps1 (never committed).
     Run `cheat` for the full command list.
    ===========================================================================
#>

$script:ProfileTimer = [System.Diagnostics.Stopwatch]::StartNew()

# --- defaults --------------------------------------------------------------
$Global:PSProfile = [ordered]@{
    Root            = Split-Path -Parent $PSCommandPath
    Theme           = 'catppuccin-mocha'
    ShowBanner      = $true
    ShowUser        = $true
    ShowHost        = $false
    ShowClock       = $true
    NerdFont        = $false
    GitPrompt       = $true
    GitAliases      = $true
    ClockFormat     = 'HH:mm:ss'
    MaxPathSegments = 4
    MinDurationMs   = 250
    NodePath        = ''
    LoadTimeMs      = 0
}
$Global:PSProfileConfigPath = Join-Path $PSProfile.Root 'profile.config.json'

# Keys that are runtime state rather than user settings.
$script:TransientKeys = @('Root', 'LoadTimeMs')

function Import-ProfileConfig {
    if (-not (Test-Path -LiteralPath $PSProfileConfigPath)) { return }
    try {
        $cfg = Get-Content -LiteralPath $PSProfileConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($p in $cfg.PSObject.Properties) {
            if ($PSProfile.Contains($p.Name) -and $p.Name -notin $script:TransientKeys) {
                $PSProfile[$p.Name] = $p.Value
            }
        }
    } catch {
        Write-Warning "profile.config.json is unreadable, using defaults: $($_.Exception.Message)"
    }
}

function Save-ProfileConfig {
    <#  Persist the current settings to profile.config.json.  #>
    [CmdletBinding()]
    param()
    try {
        $out = [ordered]@{}
        foreach ($k in $PSProfile.Keys) {
            if ($k -notin $script:TransientKeys) { $out[$k] = $PSProfile[$k] }
        }
        ($out | ConvertTo-Json -Depth 3) | Set-Content -LiteralPath $PSProfileConfigPath -Encoding UTF8
    } catch {
        Write-Warning "could not save profile.config.json: $($_.Exception.Message)"
    }
}

function Set-ProfileOption {
    <#
        .SYNOPSIS
        Change a profile setting, optionally persisting it.

        .EXAMPLE
        Set-ProfileOption ShowBanner $false -Persist
        Set-ProfileOption ClockFormat 'HH:mm' -Persist
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)][string]$Name,
        [Parameter(Mandatory, Position = 1)]$Value,
        [switch]$Persist
    )
    if (-not $PSProfile.Contains($Name)) {
        Write-Host "  unknown option '$Name'. Known options:" -ForegroundColor Red
        $PSProfile.Keys | Where-Object { $_ -notin $script:TransientKeys } |
            ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray }
        return
    }
    $PSProfile[$Name] = $Value
    if ($Name -eq 'NerdFont') { Sync-Glyphs }
    if ($Name -eq 'Theme')    { Set-PromptTheme $Value }
    if ($Persist) { Save-ProfileConfig }
}

Register-ArgumentCompleter -CommandName Set-ProfileOption -ParameterName Name -ScriptBlock {
    param($cmd, $param, $word)
    $PSProfile.Keys | Where-Object { $_ -like "$word*" -and $_ -notin @('Root', 'LoadTimeMs') } |
        ForEach-Object { [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_) }
}

function Show-ProfileOption {
    <#  Current settings and where they are stored.  #>
    [CmdletBinding()]
    param()
    Write-Host ''
    foreach ($k in $PSProfile.Keys) {
        Write-Host ("   {0,-16} {1}" -f $k, $PSProfile[$k])
    }
    Write-Host ''
    Write-Host "   config  $PSProfileConfigPath" -ForegroundColor DarkGray
    Write-Host ''
}

Import-ProfileConfig

# --- console ---------------------------------------------------------------
# Box-drawing glyphs need a UTF-8 code page; 5.1 defaults to the OEM one.
try {
    [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false
    $Global:OutputEncoding    = [Console]::OutputEncoding
} catch { }

# --- modules ---------------------------------------------------------------
$profileD = Join-Path $PSProfile.Root 'profile.d'
if (Test-Path -LiteralPath $profileD) {
    foreach ($file in (Get-ChildItem -LiteralPath $profileD -Filter '*.ps1' | Sort-Object Name)) {
        try {
            . $file.FullName
        } catch {
            Write-Host "  profile module failed: $($file.Name)" -ForegroundColor Red
            Write-Host "    $($_.Exception.Message)" -ForegroundColor DarkRed
        }
    }
} else {
    Write-Warning "profile.d not found under $($PSProfile.Root); running bare."
}

# --- activate --------------------------------------------------------------
try {
    Sync-Glyphs
    Set-PromptTheme $PSProfile.Theme
    Import-DirectoryFrecency
} catch {
    Write-Host "  profile activation error: $($_.Exception.Message)" -ForegroundColor Red
}

$script:ProfileTimer.Stop()
$PSProfile.LoadTimeMs = [int]$script:ProfileTimer.Elapsed.TotalMilliseconds

# Convenience defaults are scoped to the REPL. Applying them globally would
# change the output of every script run through this shell, including tooling.
if (Test-InteractiveShell) {
    $PSDefaultParameterValues['Format-Table:AutoSize'] = $true
    $PSDefaultParameterValues['Receive-Job:Keep']      = $true

    if ($PSProfile.ShowBanner) { Show-Banner }
}
