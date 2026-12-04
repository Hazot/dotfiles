# Windows counterpart of update.sh: pull the dotfiles and independent config repos, only when
# it's safe, then refresh the links. Pulls only when: repo exists, working tree is clean and on main.
# Never touches feature branches.

$repos = @(
    (Join-Path $HOME 'dotfiles'),
    (Join-Path $env:LOCALAPPDATA 'nvim')
)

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

# Regenerate the herdr config and re-link plugins from what was pulled
& (Join-Path $PSScriptRoot 'install.ps1') -Link
