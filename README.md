# PowerShell profile

A themed, dependency-free PowerShell profile for Windows PowerShell 5.1.

No oh-my-posh, no starship, no Nerd Font required. Everything — the prompt,
the colour themes, the directory listing, the git integration — is plain
PowerShell in this folder, so it works on a locked-down machine with nothing
but PowerShell and git installed.

```
╭─ user · ~\Documents\WindowsPowerShell  ● main ──────────────── » 1.24s · ✓ · ○ 09:41:07
╰─❯
```

## Installation

This profile loads automatically from `~\Documents\WindowsPowerShell` when you
open **Windows PowerShell 5.1**. PowerShell 7 (`pwsh`) uses a different folder
(`~\Documents\PowerShell`) and will not pick this up unless you symlink or copy
it there yourself.

### Prerequisites

| Component | Required? | Notes |
| --------- | --------- | ----- |
| Windows PowerShell 5.1 | Yes | Built into Windows 10/11 |
| Git | Strongly recommended | Git prompt, aliases, and PATH wiring expect it |
| PSReadLine | Bundled | Ships with Windows; upgrade optional (see below) |
| Monospace font | Recommended | Cascadia Code or JetBrains Mono for prompt glyphs |
| Node.js | Optional | Auto-detected from `~\workspace\installed\node-v*`, or set `NodePath` |

Install the recommended tools with winget:

```powershell
winget install --id Git.Git -e
winget install --id Microsoft.CascadiaCode -e
```

### Clone into the profile folder

Back up any existing profile, then clone this repo into the path Windows
PowerShell reads on startup:

```powershell
# Back up any existing profile first
Rename-Item $HOME\Documents\WindowsPowerShell WindowsPowerShell.bak -ErrorAction SilentlyContinue

# SSH
git clone git@github.com:soumya-sitak/powershell-5-profile.git $HOME\Documents\WindowsPowerShell

# or HTTPS
git clone https://github.com/soumya-sitak/powershell-5-profile.git $HOME\Documents\WindowsPowerShell
```

Open a new **Windows PowerShell** window (not `pwsh`) so the profile loads.

### Local-only files (not in git)

Two files stay on your machine and are listed in `.gitignore`:

**`profile.config.json`** — per-machine preferences (theme, banner, clock, and
so on). You do not need to create this file manually; it appears the first time
you persist a setting, for example:

```powershell
theme nord -Persist
Set-ProfileOption ShowClock $false -Persist
```

Until then, the defaults in `Microsoft.PowerShell_profile.ps1` apply.

**`profile.secrets.ps1`** — API keys and tokens. Copy the template and edit
locally:

```powershell
Copy-Item profile.secrets.example.ps1 profile.secrets.ps1
# then edit profile.secrets.ps1 with your keys
```

### Optional extras

After the profile loads, run the built-in installer for PSReadLine upgrades and
(optionally) a Nerd Font:

```powershell
. $PROFILE                            # reload, or open a new shell
Install-ProfileExtras                 # PSReadLine 2.3+ if outdated
Install-ProfileExtras -IncludeFont    # Cascadia Nerd Font via winget
Set-ProfileOption NerdFont $true -Persist   # only after installing a Nerd Font
```

Set your terminal font in Windows Terminal or the console properties:

- **Standard glyphs** (default): Cascadia Code or JetBrains Mono
- **Nerd Font glyphs** (`NerdFont = $true`): CaskaydiaCove Nerd Font

Check glyph coverage with `Test-Glyph` — placeholder boxes mean your font is
missing characters from the active set.

### Verify

```powershell
Test-Glyph
Show-ProfileOption
cheat
Measure-ProfileStartup
```

Inside a git repository, the prompt should show branch name and status counters.
Box-drawing characters should render cleanly — if not, check your font and that
profile files are saved as UTF-8 with BOM (see [Tips](#tips)).

## Layout

| Path                               | Purpose                                              |
| ---------------------------------- | ---------------------------------------------------- |
| `Microsoft.PowerShell_profile.ps1` | Loader and settings. Dot-sources everything below.    |
| `profile.d\00-core.ps1`            | ANSI colour primitives, glyph sets, host detection    |
| `profile.d\10-theme.ps1`           | Eight colour palettes, live theme switching           |
| `profile.d\20-prompt.ps1`          | The two-line git-aware prompt                         |
| `profile.d\30-psreadline.ps1`      | Syntax colours, history behaviour, key bindings       |
| `profile.d\40-navigation.ps1`      | Frecency directory jumping, colourised listings       |
| `profile.d\50-utils.ps1`           | Everyday helper commands                              |
| `profile.d\60-git.ps1`             | Short git wrappers                                    |
| `profile.d\70-aliases.ps1`         | Short names for everything                            |
| `profile.d\80-integrations.ps1`    | PATH wiring, Node toolchain, secrets, session hooks   |
| `profile.d\90-banner.ps1`          | Startup splash, `sysinfo`, `cheat`                    |
| `profile.secrets.example.ps1`      | Template to copy for `profile.secrets.ps1`            |

Local-only files (`profile.config.json`, `profile.secrets.ps1`) are described
in [Installation](#local-only-files-not-in-git). Use `profile.secrets.example.ps1`
as the starting point for secrets.

Files load in filename order. To add your own, drop a `95-mine.ps1` into
`profile.d`; it will be picked up automatically. If a module throws, the loader
reports which one and keeps going, so a broken edit never leaves you without a
shell.

Run `cheat` for the full command list.

## The prompt

Left side, in order: elevation star, username, current path (with `~` and
middle-ellipsis for deep trees), then git.

The git segment shows the branch, then only the counters that are non-zero:

| Marker | Meaning                            |
| ------ | ---------------------------------- |
| `✓`    | working tree clean                 |
| `+n`   | staged changes                     |
| `~n`   | unstaged modifications             |
| `?n`   | untracked files                    |
| `!n`   | merge conflicts (branch turns red) |
| `$n`   | stashes                            |
| `↑n`   | commits ahead of upstream          |
| `↓n`   | commits behind upstream            |

The branch is green when clean, amber when dirty, red on conflict. Detached
HEAD shows the short SHA plus `detached`, and a repo with no commits yet shows
`main (empty)`.

Right side: how long the last command took (only above `MinDurationMs`), a
`✓` or `✗ <code>` exit indicator, and a clock. When the window is too narrow
for both halves, the right side is dropped rather than wrapping.

## Themes

```powershell
theme                    # list all eight with colour swatches
theme tokyo-night        # apply for this session
theme nord -Persist      # apply and remember
colors                   # preview every slot of the active theme
```

Available: `catppuccin-mocha` (default), `tokyo-night`, `dracula`, `nord`,
`gruvbox-dark`, `rose-pine`, `everforest`, `synthwave`.

Switching a theme restyles the prompt, PSReadLine syntax highlighting and
directory listings together, because they all read the same palette.

## Settings

```powershell
Show-ProfileOption                              # current values
Set-ProfileOption ShowClock $false -Persist     # change one
```

| Option            | Default             | Effect                                            |
| ----------------- | ------------------- | ------------------------------------------------- |
| `Theme`           | `catppuccin-mocha`  | Colour palette                                     |
| `ShowBanner`      | `$true`             | Startup splash                                     |
| `ShowUser`        | `$true`             | Username in the prompt                             |
| `ShowHost`        | `$false`            | Append `@hostname`                                 |
| `ShowClock`       | `$true`             | Clock on the right                                 |
| `NerdFont`        | `$false`            | Use Nerd Font glyphs (needs a patched font)        |
| `GitPrompt`       | `$true`             | Git segment. Turn off in huge repos.               |
| `GitAliases`      | `$true`             | Register `gs`, `ga`, `gc`, ...                     |
| `ClockFormat`     | `HH:mm:ss`          | .NET format string                                 |
| `MaxPathSegments` | `4`                 | Before the path is middle-ellipsised               |
| `MinDurationMs`   | `250`               | Hide timings faster than this                      |
| `NodePath`        | `''`                | Pin a Node install instead of auto-detecting       |

Settings are written to `profile.config.json` only when you pass `-Persist`.

Node is auto-detected from the newest `node-v*` folder under
`~\workspace\installed`, or pin a specific install with
`Set-ProfileOption NodePath '<dir>' -Persist`.

## Tips

`ls`, `cat`, `rm`, `cp` and `mv` are deliberately left as the built-in aliases
so existing scripts keep working. The pretty listing is `ll` / `la`.

`gc` is the one built-in this profile shadows — it is normally `Get-Content`,
and becomes `git commit`. Set `GitAliases` to `$false` if you would rather keep
`Get-Content`. `git pull` and `git push` are `gpull` / `gpush` rather than
`gpl` / `gps`, because `gps` is a protected alias for `Get-Process` that
PowerShell refuses to reassign.

Every file in this folder is saved as **UTF-8 with BOM**. Windows PowerShell 5.1
reads BOM-less files as Windows-1252, which turns every box-drawing character
into mojibake. If you edit these files, make sure your editor keeps the BOM.

Run `Measure-ProfileStartup` to check cold-start time on your machine.
