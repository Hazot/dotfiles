# Kevin's PowerShell profile (Windows PowerShell 5.1 and PowerShell 7).
# $PROFILE only dot-sources this file (written by windows/install.ps1), so a git pull updates it.
# Same names as ~/.config/shell/aliases.sh. Keep this file ASCII: 5.1 reads BOM-less files as ANSI.

$DotfilesDir = Split-Path -Parent $PSScriptRoot

## Line editing (mirrors ~/.config/bash/inputrc and the zsh plugins, keeps PowerShell's Windows edit mode)
# Syntax highlighting is built into PSReadLine (zsh-syntax-highlighting).
$psrl = Get-Module PSReadLine
if ($psrl) {
    Set-PSReadLineOption -BellStyle None -HistoryNoDuplicates -MaximumHistoryCount 10000
    # Lines starting with a space are not saved (bash HISTCONTROL=ignorespace)
    Set-PSReadLineOption -AddToHistoryHandler { param($line) -not $line.StartsWith(' ') }
    # Tab cycles through matches in a menu, Shift+Tab goes back
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    Set-PSReadLineKeyHandler -Key Shift+Tab -Function TabCompletePrevious
    # Up/Down search history by what's already typed
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
    # Grey suggestion from history as you type, Right arrow accepts it (zsh-autosuggestions).
    # Needs PSReadLine 2.2+; Windows PowerShell ships 2.0, install.ps1 offers the update.
    if ($psrl.Version -ge [version]'2.2.0') {
        Set-PSReadLineOption -PredictionSource History -PredictionViewStyle InlineView
    }
}
Remove-Variable psrl

## Environment
if (Get-Command nvim -ErrorAction SilentlyContinue) { $env:EDITOR = 'nvim'; $env:VISUAL = 'nvim' }

## Dotfiles
function dfu { & (Join-Path $DotfilesDir 'windows\update.ps1') }
function dfs { git -C $DotfilesDir status -s }

## General
function .. { Set-Location .. }
function ... { Set-Location ..\.. }
function mkcd([string]$Path) { New-Item -ItemType Directory -Force -Path $Path | Out-Null; Set-Location -LiteralPath $Path }
function ll { Get-ChildItem -Force @args }
function la { Get-ChildItem -Force -Name @args }
function l { Get-ChildItem -Name @args }

# Call the real program, not this function (fd and rg wrap themselves)
function Invoke-App([string]$Name, [object[]]$Arguments) {
    $app = Get-Command $Name -CommandType Application -ErrorAction Stop | Select-Object -First 1
    & $app.Source @Arguments
}
if (Get-Command fd -CommandType Application -ErrorAction SilentlyContinue) { function fd { Invoke-App fd (@('--no-ignore') + $args) } }
if (Get-Command rg -CommandType Application -ErrorAction SilentlyContinue) { function rg { Invoke-App rg (@('--no-ignore') + $args) } }
if (Get-Command nvim -ErrorAction SilentlyContinue) { function vim { nvim @args } }

## Git
function gs { git status @args }
function gits { git status . @args }
function guno { git status -uno @args }
function gitsuno { git status -uno . @args }
function gpp { git pull; if ($?) { git push } }
function ga { git add @args }
function gitu { git add -u . @args }
function gita { git add --all @args }
function giat { git add --all @args }
function gitc { git commit -m @args }
function gitf { git fetch @args }
function gf { git fetch @args }
function gfp { git fetch --prune @args }
function gfa { git fetch --all @args }
function gaf { git fetch --all @args }
function gitchk { git checkout @args }
function gchk { git checkout @args }
function gitbr { git branch @args }
function gbr { git branch @args }
function gbra { git branch --all @args }
function gpush { git push @args }
function gpull { git pull @args }
function gpul { git pull @args }
function gupll { git pull @args }
function gdiff { git diff @args }
function gdif { git diff @args }
function glog { git log --all --decorate --oneline --graph @args }
function glogp { git log --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset' --abbrev-commit --date=relative --no-merges @args }
function gitls { git ls-tree -r HEAD --name-only @args }

## Python
function ju { jupyter notebook --no-browser @args }
function julab { jupyter lab --no-browser @args }
function sov { . .\.venv\Scripts\Activate.ps1 }   # defines a global deactivate
function dc { deactivate }

## z: jump to the most visited directory matching all args (z foo bar), same logic as .bashrc
$ZData = Join-Path $HOME '.local\share\z'
$global:ZLast = $null
function Add-ZEntry {
    $dir = (Get-Location).ProviderPath
    if (-not $dir -or $dir -eq $HOME -or $dir -eq $global:ZLast) { return }
    $global:ZLast = $dir
    $lines = @($dir)
    if (Test-Path -LiteralPath $ZData) { $lines += @(Get-Content -LiteralPath $ZData -TotalCount 2000) }
    else { New-Item -ItemType Directory -Force -Path (Split-Path $ZData) | Out-Null }
    Set-Content -LiteralPath $ZData -Value $lines
}
function z {
    if ($args.Count -eq 0) { Set-Location $HOME; return }
    if (-not (Test-Path -LiteralPath $ZData)) { return }
    $words = @($args | ForEach-Object { "$_".ToLower() })
    $counts = @{}
    foreach ($line in Get-Content -LiteralPath $ZData) {
        $lower = $line.ToLower()
        $ok = $true
        foreach ($w in $words) { if (-not $lower.Contains($w)) { $ok = $false; break } }
        if ($ok) { $counts[$line] = 1 + [int]$counts[$line] }
    }
    $best = $counts.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    if ($best -and (Test-Path -LiteralPath $best.Key -PathType Container)) { Set-Location -LiteralPath $best.Key }
    else { Write-Error "z: no match for '$args'" }
}

## Prompt: user@host dir (branch) $   ($ turns red when the last command failed)
function prompt {
    $ok = $?
    $code = $global:LASTEXITCODE   # the git calls below would overwrite it
    Add-ZEntry
    $e = [char]27
    $dir = (Get-Location).ProviderPath
    if ($dir -and $dir.StartsWith($HOME, [StringComparison]::OrdinalIgnoreCase)) { $dir = '~' + $dir.Substring($HOME.Length) }
    $branch = git symbolic-ref --short HEAD 2>$null
    if (-not $branch) { $branch = git rev-parse --short HEAD 2>$null }
    $branchText = ''
    if ($branch) { $branchText = " ($branch)" }
    $who = "$env:USERNAME@$($env:COMPUTERNAME.ToLower())"
    $Host.UI.RawUI.WindowTitle = "${who}: $dir"
    $sym = '$'
    if (-not $ok) { $sym = "${e}[01;31m`$${e}[00m" }
    $global:LASTEXITCODE = $code
    "${e}[01;32m${who}${e}[00m ${e}[01;94m${dir}${e}[00m${e}[33m${branchText}${e}[00m $sym "
}

## Oh My Posh (powerlevel10k counterpart), replaces the prompt above when installed.
# Theme: windows/prompt.omp.json. Icons need a Nerd Font in the terminal (install.ps1 offers one).
if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    $env:VIRTUAL_ENV_DISABLE_PROMPT = 1      # the theme shows the venv itself
    function Set-PoshContext { Add-ZEntry }  # Oh My Posh calls this before each prompt: keeps z fed
    oh-my-posh init pwsh --config (Join-Path $PSScriptRoot 'prompt.omp.json') | Invoke-Expression
}

## AI tool aliases (ai-config) and machine-specific settings, last so they can override
foreach ($f in @(Get-ChildItem (Join-Path $HOME '.config\ai-config\shell.d\*.ps1') -ErrorAction SilentlyContinue)) { . $f.FullName }
foreach ($f in @((Join-Path $HOME '.config\shell\local.ps1'), (Join-Path $HOME '.config\keys.ps1'))) {
    if (Test-Path -LiteralPath $f) { . $f }
}
Remove-Variable f -ErrorAction SilentlyContinue
