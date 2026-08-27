# ---------------------------------------------------------------------------
#  80-integrations : PATH wiring, toolchains, secrets, session hooks
# ---------------------------------------------------------------------------

function Add-ToPath {
    <#
        .SYNOPSIS
        Prepend a directory to PATH for this session, skipping duplicates.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)][string]$Path,
        [switch]$Append
    )
    if (-not (Test-Path -LiteralPath $Path)) { return }
    $resolved = (Resolve-Path -LiteralPath $Path).Path.TrimEnd('\')
    $current = $env:PATH -split ';' | Where-Object { $_ }
    foreach ($p in $current) {
        if ($p.TrimEnd('\') -eq $resolved) { return }
    }
    $env:PATH = if ($Append) { "$env:PATH;$resolved" } else { "$resolved;$env:PATH" }
}

# --- Node.js ---------------------------------------------------------------
# The previous profile wrapped node/npm/npx in functions, and the npm/npx ones
# pointed at the install *directory* instead of npm.cmd, so they never worked.
# Putting the directory on PATH fixes all of them at once (including corepack)
# and keeps `where.exe node` honest.

function Register-NodeToolchain {
    [CmdletBinding()]
    param([string]$SearchRoot = (Join-Path $env:USERPROFILE 'workspace\installed'))

    if ($PSProfile.NodePath -and (Test-Path -LiteralPath $PSProfile.NodePath)) {
        Add-ToPath $PSProfile.NodePath
        return $PSProfile.NodePath
    }
    if (-not (Test-Path -LiteralPath $SearchRoot)) { return $null }

    # Highest version wins, so upgrading Node needs no profile edit.
    $candidate = Get-ChildItem -LiteralPath $SearchRoot -Directory -Filter 'node-v*' -ErrorAction SilentlyContinue |
        Sort-Object {
            if ($_.Name -match 'node-v(\d+)\.(\d+)\.(\d+)') {
                [version]("{0}.{1}.{2}" -f $Matches[1], $Matches[2], $Matches[3])
            } else { [version]'0.0.0' }
        } -Descending | Select-Object -First 1

    if ($candidate -and (Test-Path -LiteralPath (Join-Path $candidate.FullName 'node.exe'))) {
        Add-ToPath $candidate.FullName
        return $candidate.FullName
    }
    $null
}

$Global:NodeHome = Register-NodeToolchain

# Node's global package bin, if npm was ever used with -g.
Add-ToPath (Join-Path $env:APPDATA 'npm')

# --- Git -------------------------------------------------------------------
Add-ToPath (Join-Path $env:LOCALAPPDATA 'Programs\Git\cmd')

# --- Editor ----------------------------------------------------------------
# Resolved on demand: a failed Get-Command walks the whole PATH, which cost
# ~150ms of startup when neither editor was on it.

function Get-PreferredEditor {
    if ($script:ResolvedEditor) { return $script:ResolvedEditor }
    foreach ($ed in 'cursor', 'code', 'notepad++') {
        if (Get-Command $ed -ErrorAction SilentlyContinue) {
            $script:ResolvedEditor = $ed
            return $ed
        }
    }
    $script:ResolvedEditor = 'notepad'
    'notepad'
}

# --- Secrets ---------------------------------------------------------------
# API keys live in profile.secrets.ps1, which is git-ignored.

$script:SecretsFile = Join-Path $PSProfile.Root 'profile.secrets.ps1'
if (Test-Path -LiteralPath $script:SecretsFile) {
    try { . $script:SecretsFile }
    catch { Write-Warning "profile.secrets.ps1 failed to load: $($_.Exception.Message)" }
}

function Set-PersistentEnvironmentVariable {
    <#
        .SYNOPSIS
        Set an environment variable for this session and for future ones.

        .EXAMPLE
        Set-PersistentEnvironmentVariable MY_API_KEY 'your-key-here'
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory, Position = 0)][string]$Name,
        [Parameter(Mandatory, Position = 1)][string]$Value,
        [ValidateSet('User', 'Machine')][string]$Scope = 'User'
    )
    if ($PSCmdlet.ShouldProcess("$Name ($Scope)", 'Set environment variable')) {
        [Environment]::SetEnvironmentVariable($Name, $Value, $Scope)
        Set-Item -Path "Env:$Name" -Value $Value
    }
}

# --- Session hooks ---------------------------------------------------------
Register-EngineEvent -SourceIdentifier PowerShell.Exiting -SupportEvent -Action {
    try { Save-DirectoryFrecency } catch { }
} | Out-Null
