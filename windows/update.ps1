# Windows counterpart of update.sh: pull the dotfiles and independent config repos, only when
# it's safe, then refresh the links. Pulls only when: repo exists, working tree is clean and on main.
# Never touches feature branches.

$repos = @(
    (Join-Path $HOME 'dotfiles'),
    (Join-Path $env:LOCALAPPDATA 'nvim'),
    (Join-Path $HOME 'Agents\ai-config')
)

$aiConfig = Join-Path $HOME 'Agents\ai-config'
$aiConfigBefore = $null
if (Test-Path -LiteralPath (Join-Path $aiConfig '.git')) { $aiConfigBefore = git -C $aiConfig rev-parse HEAD }

foreach ($repo in $repos) {
    if (-not (Test-Path -LiteralPath (Join-Path $repo '.git'))) { Write-Host "skip ${repo}: not a git repo"; continue }
    $branch = git -C $repo symbolic-ref --short HEAD 2>$null
    if ($branch -ne 'main') {
        $where = 'detached HEAD'
        if ($branch) { $where = $branch }
        Write-Host "skip ${repo}: on $where, not main"
        continue
    }
    if (git -C $repo status --porcelain) { Write-Host "skip ${repo}: uncommitted changes"; continue }
    Write-Host -NoNewline "pull ${repo}: "
    git -C $repo pull --ff-only --quiet
    if ($LASTEXITCODE -eq 0) { Write-Host 'ok' } else { Write-Host 'failed (diverged?)' }
}

# ai-config renders ~/.claude/CLAUDE.md and links its files: rerun its installer (a bash script,
# run with Git Bash) when the pull brought new commits. Only changes are shown.
if ($aiConfigBefore -and (git -C $aiConfig rev-parse HEAD) -ne $aiConfigBefore) {
    # Git Bash's bin\bash.exe sits a level or two above git.exe (cmd\, bin\ or ucrt64\bin\).
    # Never the System32 bash.exe, which is WSL.
    $gitBash = $null
    $dir = Split-Path (Get-Command git).Source
    for ($i = 0; $i -lt 3 -and $dir -and -not $gitBash; $i++) {
        $candidate = Join-Path $dir 'bin\bash.exe'
        if (Test-Path -LiteralPath $candidate) { $gitBash = $candidate }
        $dir = Split-Path $dir
    }
    if ($gitBash) {
        Write-Host 'ai-config changed, running its installer'
        & $gitBash "$($aiConfig -replace '\\', '/')/install.sh" |
            Where-Object { $_ -notmatch '\((already linked|up to date)\)$|^Shell:|_ai_f' }
    } else { Write-Warning 'Git Bash not found: run ~/Agents/ai-config/install.sh from Git Bash' }
}

# Regenerate the herdr config and re-link plugins from what was pulled
& (Join-Path $PSScriptRoot 'install.ps1') -Link
