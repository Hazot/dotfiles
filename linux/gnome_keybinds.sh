#!/usr/bin/env bash
# GNOME keybindings (Linux only). Run by hand: bash ~/dotfiles/linux/gnome_keybinds.sh
# GNOME defaults are kept next to the custom bindings.
set -euo pipefail

command -v gsettings >/dev/null || { echo "gsettings not found (GNOME only)" >&2; exit 1; }

WM=org.gnome.desktop.wm.keybindings
MUTTER=org.gnome.mutter.keybindings

# Super+N: open Nth dock app, Ctrl+Super+N: go to workspace N
for i in $(seq 1 9); do
    gsettings set org.gnome.shell.keybindings switch-to-application-${i} "['<Super>${i}']"
    gsettings set $WM switch-to-workspace-${i} "['<Control><Super>${i}']"
done

# Ctrl+Super+hjkl: tile left, restore, maximize, tile right.
# No Left/Right arrows on window moves, so apps keep Super+Left/Right.
# Ubuntu's Tiling Assistant extension empties the mutter/wm versions of these keys
# every time it is enabled (each login), so set them on the extension when it is enabled.
TA=org.gnome.shell.extensions.tiling-assistant
if gnome-extensions list --enabled 2>/dev/null | grep -qx 'tiling-assistant@ubuntu.com'; then
    gsettings set $TA tile-left-half  "['<Super>KP_4', '<Control><Super>h']"
    gsettings set $TA restore-window  "['<Super>Down', '<Control><Super>j']"
    gsettings set $TA tile-maximize   "['<Super>Up', '<Super>KP_5', '<Control><Super>k']"
    gsettings set $TA tile-right-half "['<Super>KP_6', '<Control><Super>l']"
else
    gsettings set $MUTTER toggle-tiled-left  "['<Control><Super>h']"
    gsettings set $WM     unmaximize         "['<Super>Down', '<Alt>F5', '<Control><Super>j']"
    gsettings set $WM     maximize           "['<Super>Up', '<Control><Super>k']"
    gsettings set $MUTTER toggle-tiled-right "['<Control><Super>l']"
fi

# Shift+Ctrl+Super+hjkl: move window to the monitor left, down, up, right (no Left/Right arrows)
gsettings set $WM move-to-monitor-left  "['<Shift><Control><Super>h']"
gsettings set $WM move-to-monitor-down  "['<Shift><Super>Down', '<Shift><Control><Super>j']"
gsettings set $WM move-to-monitor-up    "['<Shift><Super>Up', '<Shift><Control><Super>k']"
gsettings set $WM move-to-monitor-right "['<Shift><Control><Super>l']"

# Super+Alt+h/l: go to workspace left/right, add Shift to take the window along
gsettings set $WM switch-to-workspace-left  "['<Super>Page_Up', '<Super><Alt>Left', '<Control><Alt>Left', '<Super><Alt>h']"
gsettings set $WM switch-to-workspace-right "['<Super>Page_Down', '<Super><Alt>Right', '<Control><Alt>Right', '<Super><Alt>l']"
gsettings set $WM move-to-workspace-left    "['<Shift><Super>Page_Up', '<Shift><Super><Alt>h']"
gsettings set $WM move-to-workspace-right   "['<Shift><Super>Page_Down', '<Shift><Super><Alt>l']"

# Shift+Super+S: screenshot UI (replaces the default Print key)
gsettings set org.gnome.shell.keybindings show-screenshot-ui "['<Shift><Super>s']"

# Super+N: notification list (default Super+V). Frees Super+N from focus-active-notification.
gsettings set org.gnome.shell.keybindings focus-active-notification "[]"
gsettings set org.gnome.shell.keybindings toggle-message-tray "['<Super>n', '<Super>m']"

# Super+V and Super+Ctrl+Shift+V: GPaste clipboard history menu (panel popup)
# GPaste's own shortcuts (show-history, launch-ui) don't work on Wayland: GNOME 45+
# refuses GPaste's GrabAccelerators call ("GrabAccelerators is not allowed" in
# journalctl --user), so GPaste falls back to X11 grabs that only fire while an
# XWayland app has focus (never in kitty or other native Wayland apps).
# Fix: clear GPaste's shortcuts and bind GNOME custom shortcuts that ask the GPaste
# daemon over D-Bus to show its history; the GPaste shell extension then opens its
# panel menu. Needs the extension enabled (log out and back in after installing it):
#   gnome-extensions enable GPaste@gnome-shell-extensions.gnome.org
# Don't run another clipboard manager extension (e.g. Pano) alongside it.
if gsettings list-schemas | grep -qx org.gnome.GPaste; then
    gsettings set org.gnome.GPaste show-history ''
    gsettings set org.gnome.GPaste launch-ui ''

    MK=org.gnome.settings-daemon.plugins.media-keys
    CK_DIR=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings
    GPASTE_SHOW='gdbus call --session --dest org.gnome.GPaste --object-path /org/gnome/GPaste --method org.gnome.GPaste2.ShowHistory'
    custom_key() {   # custom_key ID NAME BINDING COMMAND: create or update, keep other custom shortcuts
        local path="$CK_DIR/$1/" list
        gsettings set "$MK.custom-keybinding:$path" name "$2"
        gsettings set "$MK.custom-keybinding:$path" binding "$3"
        gsettings set "$MK.custom-keybinding:$path" command "$4"
        list=$(gsettings get $MK custom-keybindings)
        [[ "$list" == *"'$path'"* ]] && return 0
        if [[ "$list" == "@as []" || "$list" == "[]" ]]; then list="['$path']"; else list="${list%]}, '$path']"; fi
        gsettings set $MK custom-keybindings "$list"
    }
    custom_key gpaste-1 'GPaste history'       '<Super>v'                 "$GPASTE_SHOW"
    custom_key gpaste-2 'GPaste history (alt)' '<Super><Control><Shift>v' "$GPASTE_SHOW"
fi

# Super+E: open home folder
gsettings set org.gnome.settings-daemon.plugins.media-keys home "['<Super>e']"

echo "Done"
