# Keyboard repeat (Windows). Same values as linux/gnome_settings.sh: 200 ms delay, 15 ms between repeats.
#   & "$HOME\dotfiles\windows\keyboard_settings.ps1"                     apply 200 / 15
#   & "$HOME\dotfiles\windows\keyboard_settings.ps1" -Delay 180 -Rate 12  other values
#   & "$HOME\dotfiles\windows\keyboard_settings.ps1" -Show               print, change nothing
#   & "$HOME\dotfiles\windows\keyboard_settings.ps1" -Reset              Windows defaults
# The Control Panel sliders stop at ~250 ms / ~30 per second, so this uses the FilterKeys
# accessibility feature, which takes exact milliseconds. Applied at once through
# SystemParametersInfo (no sign-out) and saved to HKCU. The sliders are also set to their
# fastest, as a fallback if FilterKeys gets turned off. No admin needed.
[CmdletBinding(DefaultParameterSetName = 'Apply')]
param(
    [Parameter(ParameterSetName = 'Apply')][ValidateRange(50, 2000)][int]$Delay = 200,
    [Parameter(ParameterSetName = 'Apply')][ValidateRange(5, 500)][int]$Rate = 15,
    [Parameter(ParameterSetName = 'Reset', Mandatory)][switch]$Reset,
    [Parameter(ParameterSetName = 'Show', Mandatory)][switch]$Show
)
$ErrorActionPreference = 'Stop'

# Compiled once per session; re-running the script in the same shell reuses it.
if (-not ('KbRepeat' -as [type])) { Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class KbRepeat {
    [StructLayout(LayoutKind.Sequential)]
    public struct FILTERKEYS {
        public uint cbSize;
        public uint dwFlags;
        public uint iWaitMSec;    // DelayBeforeAcceptance
        public uint iDelayMSec;   // AutoRepeatDelay
        public uint iRepeatMSec;  // AutoRepeatRate
        public uint iBounceMSec;  // BounceTime
    }

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(uint action, uint param, ref FILTERKEYS fk, uint winIni);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(uint action, uint param, IntPtr pv, uint winIni);
}
'@ }

$SPI_GETFILTERKEYS       = 0x0032
$SPI_SETFILTERKEYS       = 0x0033
$SPI_SETKEYBOARDSPEED    = 0x000B
$SPI_SETKEYBOARDDELAY    = 0x0017
$SPIF_SAVE_AND_BROADCAST = 0x03   # SPIF_UPDATEINIFILE | SPIF_SENDCHANGE

# FilterKeys flags. FKF_HOTKEYACTIVE (0x04) is left off: holding Right Shift 8 s won't toggle it.
$FKF_FILTERKEYSON  = 0x01
$FKF_AVAILABLE     = 0x02
$FKF_CONFIRMHOTKEY = 0x08
$FKF_HOTKEYSOUND   = 0x10
$WINDOWS_DEFAULT_FLAGS = 126

function Get-Win32Error { [Runtime.InteropServices.Marshal]::GetLastWin32Error() }

function Get-FilterKeys {
    $fk = New-Object KbRepeat+FILTERKEYS
    $fk.cbSize = [Runtime.InteropServices.Marshal]::SizeOf($fk)
    if (-not [KbRepeat]::SystemParametersInfo($SPI_GETFILTERKEYS, $fk.cbSize, [ref]$fk, 0)) {
        throw "SPI_GETFILTERKEYS failed (Win32 error $(Get-Win32Error))"
    }
    $fk
}

function Set-FilterKeys([uint32]$Flags, [uint32]$Wait, [uint32]$DelayMs, [uint32]$RepeatMs, [uint32]$Bounce) {
    $fk = New-Object KbRepeat+FILTERKEYS
    $fk.cbSize      = [Runtime.InteropServices.Marshal]::SizeOf($fk)
    $fk.dwFlags     = $Flags
    $fk.iWaitMSec   = $Wait
    $fk.iDelayMSec  = $DelayMs
    $fk.iRepeatMSec = $RepeatMs
    $fk.iBounceMSec = $Bounce
    if (-not [KbRepeat]::SystemParametersInfo($SPI_SETFILTERKEYS, $fk.cbSize, [ref]$fk, $SPIF_SAVE_AND_BROADCAST)) {
        throw "SPI_SETFILTERKEYS failed (Win32 error $(Get-Win32Error))"
    }
}

# KeyboardDelay: 0 (~250 ms) .. 3 (~1 s). KeyboardSpeed: 0 (~2.5/s) .. 31 (~30/s).
function Set-StandardSliders([uint32]$KeyboardDelay, [uint32]$KeyboardSpeed) {
    if (-not [KbRepeat]::SystemParametersInfo($SPI_SETKEYBOARDDELAY, $KeyboardDelay, [IntPtr]::Zero, $SPIF_SAVE_AND_BROADCAST)) {
        throw "SPI_SETKEYBOARDDELAY failed (Win32 error $(Get-Win32Error))"
    }
    if (-not [KbRepeat]::SystemParametersInfo($SPI_SETKEYBOARDSPEED, $KeyboardSpeed, [IntPtr]::Zero, $SPIF_SAVE_AND_BROADCAST)) {
        throw "SPI_SETKEYBOARDSPEED failed (Win32 error $(Get-Win32Error))"
    }
}

function Show-Settings {
    $fk = Get-FilterKeys
    $kb = Get-ItemProperty 'HKCU:\Control Panel\Keyboard'
    $on = [bool]($fk.dwFlags -band $FKF_FILTERKEYSON)
    Write-Host "FilterKeys: $(if ($on) { 'on' } else { 'off' }), delay $($fk.iDelayMSec) ms, repeat every $($fk.iRepeatMSec) ms (accept $($fk.iWaitMSec) ms, bounce $($fk.iBounceMSec) ms)"
    Write-Host "Sliders: delay $($kb.KeyboardDelay) (0-3), speed $($kb.KeyboardSpeed) (0-31)"
}

switch ($PSCmdlet.ParameterSetName) {
    'Show' { Show-Settings }
    'Reset' {
        Set-FilterKeys -Flags $WINDOWS_DEFAULT_FLAGS -Wait 1000 -DelayMs 1000 -RepeatMs 500 -Bounce 0
        Set-StandardSliders -KeyboardDelay 1 -KeyboardSpeed 31
        Write-Host 'keyboard repeat: FilterKeys off, Windows defaults restored'
        Show-Settings
    }
    'Apply' {
        $flags = $FKF_FILTERKEYSON -bor $FKF_AVAILABLE -bor $FKF_CONFIRMHOTKEY -bor $FKF_HOTKEYSOUND
        # Wait and Bounce must be 0, or keys have to be held before they register.
        Set-FilterKeys -Flags $flags -Wait 0 -DelayMs $Delay -RepeatMs $Rate -Bounce 0
        Set-StandardSliders -KeyboardDelay 0 -KeyboardSpeed 31
        Write-Host "keyboard repeat: $Delay ms delay, $Rate ms between repeats (~$([math]::Round(1000 / $Rate)) per second)"
    }
}
