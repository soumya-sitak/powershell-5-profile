# PowerShell profile (minimal, AI-engineer)

A small, fast, dependency-free Windows PowerShell 5.1 profile. One prompt,
one colour palette, one set of aliases, no theme switcher, no banner, no
glyph tests, no interactive installers. Just what a working day of jumping
between repos, running coding agents, and editing code actually needs.

```
~/Documents/WindowsPowerShell (main ~2 +1) [12.3ms] [13:34:37] >
```

## Prerequisites

| Component            | Required? | Notes |
| -------------------- | --------- | ----- |
| Windows PowerShell 5.1 | Yes     | Built into Windows 10/11 |
| Git                    | Strongly recommended | Git prompt, aliases, and PATH wiring expect it |
| PSReadLine             | Bundled  | Ships with Windows |
| Monospace font         | Recommended | Cascadia Code or JetBrains Mono |
| Node.js                | Optional | Auto-detected from `~\workspace\installed\node-v*`, or set `NodePath` |

## Install

Back up any existing profile, then clone into the path Windows PowerShell
reads on startup:

```powershell
Rename-Item $HOME\Documents\WindowsPowerShell WindowsPowerShell.bak -ErrorAction SilentlyContinue
git clone https://github.com/soumya-sitak/powershell-5-profile.git $HOME\Documents\WindowsPowerShell
```

Open a new **Windows PowerShell** window (not `pwsh`) so the profile loads.

## Local-only files (gitignored)

**`profile.config.json`** — per-machine preferences. You don't need to
create it manually; it appears the first time you run a `Set-ProfileOption
... -Persist` command.

**`profile.secrets.ps1`** — API keys and tokens. Copy the template:

```powershell
Copy-Item profile.secrets.example.ps1 profile.secrets.ps1
# then edit profile.secrets.ps1 with your values
```

The integrations module dot-sources `profile.secrets.ps1` on shell start if
it exists, so the variables it sets (`ANTHROPIC_*`, `OPENROUTER_*`, etc.)
are visible to Claude Code and other agents.

## Layout

| Path                                | Purpose                                              |
| ----------------------------------- | ---------------------------------------------------- |
| `Microsoft.PowerShell_profile.ps1`  | Loader and settings. Dot-sources everything below.   |
| `profile.d\00-core.ps1`             | ANSI colour primitives, host detection               |
| `profile.d\10-theme.ps1`            | One fixed colour palette (no switcher)               |
| `profile.d\20-prompt.ps1`           | The git-aware single-line prompt                     |
| `profile.d\30-psreadline.ps1`       | Syntax colours, history behaviour, key bindings      |
| `profile.d\40-navigation.ps1`       | Frecency directory jumping, colourised listings      |
| `profile.d\50-utils.ps1`            | Everyday helper commands                             |
| `profile.d\60-git.ps1`              | Short git wrappers                                   |
| `profile.d\70-aliases.ps1`          | Short names                                          |
| `profile.d\80-integrations.ps1`     | PATH wiring, Node toolchain, secrets, session hooks  |
| `profile.secrets.example.ps1`       | Template to copy for `profile.secrets.ps1`           |

Local-only files: `profile.config.json`, `profile.secrets.ps1`.

Files load in filename order. To add your own, drop a `95-mine.ps1` into
`profile.d`; it will be picked up automatically. If a module throws, the
loader reports which one and keeps going, so a broken edit never leaves you
without a shell.

## The prompt

The prompt is one line, in order: path, git status, duration, exit code, clock.

The git segment shows the branch, then only the counters that are non-zero:

| Marker  | Meaning                            |
| ------- | ---------------------------------- |
| `+n`    | staged changes                     |
| `~n`    | unstaged modifications             |
| `?n`    | untracked files                    |
| `!n`    | merge conflicts                    |
| `$n`    | stashes                            |
| `^n`    | commits ahead of upstream          |
| `vn`    | commits behind upstream            |

The path uses `~` for the home directory and middle-ellipsises for deep
trees (controlled by `MaxPathSegments`).

## Aliases

| Alias        | What it does                              |
| ------------ | ----------------------------------------- |
| `..` `...` `....` `.....` | `cd` up 1/2/3/4 levels      |
| `up N`       | `cd ..` N times                           |
| `home`       | `cd ~`                                    |
| `j [term]`   | Frecency-ranked directory jump            |
| `ll [path]`  | Colourised directory listing              |
| `la [path]`  | Colourised listing including hidden       |
| `mkcd`       | Create a directory tree and `cd` into it  |
| `touch`      | Create empty file(s), or bump mtime       |
| `which`      | Resolved path of a command                |
| `grep`       | Recursive text search, colourised         |
| `fd`         | Recursive filename search                 |
| `sudo`       | Re-run a command in an elevated shell     |
| `top`        | Heaviest processes by memory or CPU       |
| `killp`      | Confirm, then kill by name                |
| `hash`       | Short file hash (SHA256 by default)       |
| `path`       | Show `$env:PATH` entries, flag missing    |
| `hist`       | Search command history                    |
| `uptime`     | Boot time + uptime                        |
| `ep`         | Open the profile folder in your editor    |
| `reload`     | Re-source the profile in the current session |

`ls`, `cat`, `rm`, `cp`, `mv` are deliberately left as the built-in aliases
so existing scripts keep working. The pretty listing is `ll` / `la`.

### Git aliases (set when `GitAliases` is on, the default)

`gs` `ga` `gc` `gca` `gd` `gds` `gb` `gco` `gpull` `gpush` `gf` `glog` `gundo` `ginfo`

`gc` shadows the built-in `Get-Content` alias. Set `GitAliases` to `$false`
in `profile.config.json` if that bothers you. `gpush`/`gpull` (not `gps`/
`gpl`) because `gps` is a protected alias for `Get-Process`.

## Settings

```powershell
Show-ProfileOption                              # current values
Set-ProfileOption ShowClock $false -Persist     # change one
```

| Option            | Default      | Effect                                       |
| ----------------- | ------------ | -------------------------------------------- |
| `ShowClock`       | `$true`      | Clock on the right                           |
| `GitPrompt`       | `$true`      | Git segment. Turn off in huge repos.         |
| `GitAliases`      | `$true`      | Register `gs`, `ga`, `gc`, ...               |
| `ClockFormat`     | `HH:mm:ss`   | .NET format string                           |
| `MaxPathSegments` | `4`          | Before the path is middle-ellipsised         |
| `MinDurationMs`   | `250`        | Hide timings faster than this                |
| `NodePath`        | `''`         | Pin a Node install instead of auto-detecting |

Settings are written to `profile.config.json` only when you pass `-Persist`.

Node is auto-detected from the newest `node-v*` folder under
`~\workspace\installed`, or pin a specific install with
`Set-ProfileOption NodePath '<dir>' -Persist`.

## Tips

`reload` re-sources the profile in the current session without losing your
working directory.

`j` with no arguments prints the top 15 frecency-ranked directories. `j
foo -List` lists candidates for `foo` without jumping.

Every file in this folder is saved as **UTF-8 with BOM**. Windows
PowerShell 5.1 reads BOM-less files as Windows-1252, which turns box-
drawing characters into mojibake. If you edit these files, make sure your
editor keeps the BOM.
