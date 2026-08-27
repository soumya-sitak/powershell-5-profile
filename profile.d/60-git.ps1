# ---------------------------------------------------------------------------
#  60-git : short, opinionated git wrappers
# ---------------------------------------------------------------------------

function Invoke-GitStatus  { git status --short --branch @args }
function Invoke-GitAdd     { if ($args) { git add @args } else { git add --all } }
function Invoke-GitDiff    { git diff @args }
function Invoke-GitDiffStaged { git diff --staged @args }
function Invoke-GitBranch  { git branch @args }
function Invoke-GitCheckout{ git checkout @args }
function Invoke-GitPull    { git pull --rebase --autostash @args }
function Invoke-GitPush    { git push @args }
function Invoke-GitFetch   { git fetch --all --prune @args }

function Invoke-GitCommit {
    <#  gc 'message'  -> commit with a message, no quoting gymnastics.  #>
    [CmdletBinding()]
    param([Parameter(ValueFromRemainingArguments)][string[]]$Message)
    if (-not $Message) { git commit; return }
    git commit -m ($Message -join ' ')
}

function Invoke-GitCommitAll {
    <#  gca 'message'  -> stage everything, then commit.  #>
    [CmdletBinding()]
    param([Parameter(ValueFromRemainingArguments)][string[]]$Message)
    git add --all
    if (-not $Message) { git commit; return }
    git commit -m ($Message -join ' ')
}

function Invoke-GitLogGraph {
    <#  glog  -> compact, coloured commit graph.  #>
    [CmdletBinding()]
    param([int]$Count = 25)
    git log --graph --abbrev-commit --decorate --max-count=$Count `
        --format=format:'%C(bold blue)%h%C(reset) %C(white)%s%C(reset) %C(dim white)- %an%C(reset)%C(auto)%d%C(reset) %C(bold green)(%ar)%C(reset)'
}

function Invoke-GitUndo {
    <#  Undo the last commit but keep the changes staged.  #>
    [CmdletBinding(SupportsShouldProcess)]
    param()
    if ($PSCmdlet.ShouldProcess('HEAD', 'soft reset one commit')) {
        git reset --soft HEAD~1
    }
}

function Get-GitRepositoryOverview {
    <#
        .SYNOPSIS
        A one-screen summary of the current repository.
    #>
    [CmdletBinding()]
    param()
    $root = Get-GitRoot (Get-Location).Path
    if (-not $root) { Write-Host '  not a git repository' -ForegroundColor Yellow; return }

    $t = $PSTheme
    $branch  = git rev-parse --abbrev-ref HEAD 2>$null
    $remote  = git config --get remote.origin.url 2>$null
    $last    = git log -1 --format='%h  %s  (%an, %ar)' 2>$null
    $changed = @(git status --porcelain 2>$null).Count
    $stashes = @(git stash list 2>$null).Count

    Write-Host ''
    Write-Host ("  {0}{1}{2}" -f $t.Accent, (Split-Path -Leaf $root), $RESET)
    Write-Host ("  {0}branch {1}{2}"  -f $t.Muted, $t.Git,  $branch)
    if ($remote) { Write-Host ("  {0}remote {1}{2}" -f $t.Muted, $t.Info, $remote) }
    Write-Host ("  {0}head   {1}{2}"  -f $t.Muted, $t.Text, $last)
    Write-Host ("  {0}dirty  {1}{2} file(s), {3} stash(es){4}" -f $t.Muted, $t.Warn, $changed, $stashes, $RESET)
    Write-Host ''
}
