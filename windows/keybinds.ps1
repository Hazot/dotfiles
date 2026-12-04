# Window keybindings (Windows), the counterpart of linux/gnome_keybinds.sh. Needs PowerToys.
#   & "$HOME\dotfiles\windows\keybinds.ps1"              install (restarts PowerToys and Explorer)
#   & "$HOME\dotfiles\windows\keybinds.ps1" -NoRestart   install, apply at next sign-in
#   & "$HOME\dotfiles\windows\keybinds.ps1" -Uninstall   remove them, keep everything else
#
# Ctrl+Win+hjkl: tile left, restore, maximize, tile right (sends Win+Left/Down/Up/Right).
# Shift+Ctrl+Win+h/l: move the window to the monitor left/right (sends Win+Shift+Left/Right).
# Shift+Ctrl+Win+j/k: Windows can't move a window to a monitor below/above, so these send
#   Win+Shift+Down/Up (undo / stretch to full height) instead.
#
# Two parts:
# 1. PowerToys Keyboard Manager remaps, merged into the active profile (other remaps kept,
#    old file backed up). The triggers use the left Win key (VK 91).
# 2. DisabledHotkeys = HJKL, so Explorer stops grabbing these letters: Win+H (voice typing),
#    Win+K (Cast), Ctrl+Win+L (Live Captions). Win+L still locks: Windows handles it
#    outside Explorer. If Ctrl+Win+L locks instead of tiling right, nothing can intercept it.
param([switch]$Uninstall, [switch]$NoRestart)
$ErrorActionPreference = 'Stop'

# 1. PowerToys Keyboard Manager
$WIN = 91; $CTRL = 17; $SHIFT = 16
$LEFT = 37; $UP = 38; $RIGHT = 39; $DOWN = 40
# Pairs, not an [ordered] hashtable: indexing one with an int picks by position, not by key.
$pairs = @( @(72, $LEFT), @(74, $DOWN), @(75, $UP), @(76, $RIGHT) )   # H J K L

$remaps = foreach ($pair in $pairs) {
    $letter, $arrow = $pair
    [pscustomobject]@{ originalKeys = "$WIN;$CTRL;$letter";        exactMatch = $false; operationType = 0; newRemapKeys = "$WIN;$arrow" }
    [pscustomobject]@{ originalKeys = "$WIN;$CTRL;$SHIFT;$letter"; exactMatch = $false; operationType = 0; newRemapKeys = "$WIN;$SHIFT;$arrow" }
}
$ours = $remaps.originalKeys

# The folder exists once PowerToys has run; created here so a fresh install picks the file up.
$kbmDir = Join-Path $env:LOCALAPPDATA 'Microsoft\PowerToys\Keyboard Manager'
New-Item -ItemType Directory -Force -Path $kbmDir | Out-Null
$profileName = 'default'
$settingsPath = Join-Path $kbmDir 'settings.json'
if (Test-Path -LiteralPath $settingsPath) {
    $active = (Get-Content -LiteralPath $settingsPath -Raw | ConvertFrom-Json).properties.activeConfiguration.value
    if ($active) { $profileName = $active }
}
$configPath = Join-Path $kbmDir "$profileName.json"

if (Test-Path -LiteralPath $configPath) {
    $config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
    Copy-Item -LiteralPath $configPath "$configPath.bak-$(Get-Date -Format yyyyMMdd-HHmmss)"
} else {
    $config = [pscustomobject]@{
        remapKeys            = [pscustomobject]@{ inProcess = @() }
        remapKeysToText      = [pscustomobject]@{ inProcess = @() }
        remapShortcuts       = [pscustomobject]@{ global = @(); appSpecific = @() }
        remapShortcutsToText = [pscustomobject]@{ global = @(); appSpecific = @() }
    }
}
if (-not $config.remapShortcuts) {
    $config | Add-Member -NotePropertyName remapShortcuts -NotePropertyValue ([pscustomobject]@{ global = @(); appSpecific = @() })
}
$kept = @($config.remapShortcuts.global | Where-Object { $_ -and $_.originalKeys -notin $ours })
# @() keeps it a JSON list with 0 or 1 entries left
$config.remapShortcuts.global = @(if ($Uninstall) { $kept } else { $kept + $remaps })
# UTF-8 without BOM (Set-Content -Encoding UTF8 adds one on Windows PowerShell 5.1)
[IO.File]::WriteAllText($configPath, ($config | ConvertTo-Json -Depth 10), (New-Object Text.UTF8Encoding $false))
Write-Host "$(if ($Uninstall) { 'removed' } else { 'installed' }) Ctrl+Win+hjkl remaps in $configPath"

$ptSettings = Join-Path $env:LOCALAPPDATA 'Microsoft\PowerToys\settings.json'
if ((Test-Path -LiteralPath $ptSettings) -and
    (Get-Content -LiteralPath $ptSettings -Raw | ConvertFrom-Json).enabled.'Keyboard Manager' -eq $false) {
    Write-Warning 'Keyboard Manager is turned off in PowerToys: turn it on in PowerToys Settings'
}

# 2. DisabledHotkeys: adds or removes only HJKL, other letters are kept
$advanced = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
$current = "$((Get-ItemProperty $advanced -Name DisabledHotkeys -ErrorAction SilentlyContinue).DisabledHotkeys)"
$currentChars = @($current.ToUpper().ToCharArray())
$ourChars = @('H', 'J', 'K', 'L')
$new = if ($Uninstall) { $currentChars | Where-Object { $_ -notin $ourChars } } else { $currentChars + $ourChars }
$new = -join ($new | Sort-Object -Unique)
$explorerChanged = $new -ne $current
if ($explorerChanged) {
    if ($new) { Set-ItemProperty $advanced -Name DisabledHotkeys -Value $new -Type String }
    else { Remove-ItemProperty $advanced -Name DisabledHotkeys -ErrorAction SilentlyContinue }
    Write-Host "Explorer Win+ letters disabled: $(if ($new) { $new } else { 'none' })"
}

if ($NoRestart) {
    Write-Host 'Restart PowerToys and Explorer (or sign out) to apply.'
    exit 0
}

# PowerToys runs each module in its own PowerToys.* process: stop them all so Keyboard Manager
# reloads the config. Fails when PowerToys runs as administrator and this shell doesn't.
$procs = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'PowerToys' -or $_.Name -like 'PowerToys.*' })
$exe = ($procs | Where-Object { $_.Name -eq 'PowerToys' -and $_.Path } | Select-Object -First 1).Path
if (-not $exe) {
    $exe = @("$env:LOCALAPPDATA\PowerToys\PowerToys.exe", "$env:ProgramFiles\PowerToys\PowerToys.exe") |
        Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}
$stopped = $true
foreach ($p in $procs) {
    try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch { $stopped = $false }
}
if (-not $stopped) { Write-Warning 'Could not stop PowerToys (running as administrator?): restart it yourself' }
elseif ($exe) { Start-Sleep -Seconds 2; Start-Process $exe; Write-Host 'restarted PowerToys' }
else { Write-Warning 'PowerToys not found: install it (winget install Microsoft.PowerToys) and start it' }

# Explorer reads DisabledHotkeys only at startup. Winlogon restarts the shell by itself after
# it is killed; starting it ourselves too early opens a File Explorer window instead.
if ($explorerChanged) {
    Write-Host 'restarting Explorer (open File Explorer windows close)'
    Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    $deadline = (Get-Date).AddSeconds(10)
    while (-not (Get-Process explorer -ErrorAction SilentlyContinue) -and (Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 500
    }
    if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
}
