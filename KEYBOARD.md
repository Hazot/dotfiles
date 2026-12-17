# Keyboard

Every key remap and system shortcut these dotfiles set up, per OS. The config files are the
source of truth: when one of them changes, update this page in the same commit.

| OS | Files | Apply |
|---|---|---|
| macOS | `.config/karabiner/karabiner.json`, `.config/karabiner/assets/complex_modifications/nav-layer.json` | Karabiner reloads `karabiner.json` on save |
| Linux | `linux/keyd.conf`, `linux/gnome_keybinds.sh` | `bash linux/keyd_setup.sh`, `bash linux/gnome_keybinds.sh` |
| Windows | `windows/keybinds.ps1` (PowerToys) | `& "$HOME\dotfiles\windows\keybinds.ps1"` |

## Caps Lock navigation layer (macOS, Linux)

| Keys | Does |
|---|---|
| tap Caps | Esc |
| hold Caps + `h` `j` `k` `l` | Left, Down, Up, Right |
| hold Caps + `u` / `d` | page up / page down |
| hold Caps + `a` or `0` | start of line |
| hold Caps + `e` or `4` | end of line |

Other modifiers pass through: Caps+Shift+`a` selects to the start of the line.

On macOS the line and page keys depend on the app in front, because Home/End only scroll in
native macOS text fields:

| Caps + | kitty, Ghostty, VS Code, Sublime | Other apps |
|---|---|---|
| `a` / `0` | Home | Cmd+Left |
| `e` / `4` | End | Cmd+Right |
| `u` / `d` | Page Up / Page Down | Option+Page Up / Option+Page Down |

To add an app to the first column, add its bundle id (`defaults read /Applications/X.app/Contents/Info CFBundleIdentifier`)
to the `frontmost_application_if` conditions in `nav-layer.json`, then run
`bash macos/karabiner_setup.sh`. Edit `nav-layer.json`, not `karabiner.json`: the script
replaces the layer in `karabiner.json` with the one from `nav-layer.json`.

Linux (keyd) always sends Home/End/Page Up/Page Down. Windows has no Caps layer.

## macOS (Karabiner-Elements)

| Remap | Where | Why |
|---|---|---|
| fn/Globe and Left Ctrl swapped | every keyboard | Ctrl in the bottom-left corner |
| Left Option and Left Command swapped | Logitech keyboard (vendor 1133, product 50011) | Mac modifier order on a PC layout |
| Ctrl+`[` → Esc | everywhere | vim-style Esc outside terminals (terminals already do this) |
| Cmd+H disabled | everywhere | no accidental "hide app" |
| Ctrl+Option+`hjkl` → Ctrl+Option+arrows | everywhere | arrows on the home row, modifiers kept (for tiling shortcuts) |

If Karabiner is not running, the bottom-left key is fn again, so Ctrl+C becomes fn+C and opens
Control Center. Karabiner's menu bar icon is on to make that visible; check System Settings >
General > Login Items if it stops starting at login.

Open question: the fn/Ctrl swap matches every keyboard (`is_keyboard: true` only). If Ctrl
misbehaves on the Logitech, restrict that entry to the built-in keyboard.

## Linux (GNOME)

| Keys | Does |
|---|---|
| Super+`1`-`9` | open the Nth dock app |
| Ctrl+Super+`1`-`9` | go to workspace N |
| Ctrl+Super+`h` / `l` | tile window left / right |
| Ctrl+Super+`k` / `j` | maximize / restore |
| Shift+Ctrl+Super+`hjkl` | move window to the monitor left, down, up, right |
| Super+Alt+`h` / `l` | workspace left / right (add Shift to take the window) |
| Super+V, Super+Ctrl+Shift+V | GPaste clipboard history |
| Super+N, Super+M | notification list |
| Shift+Super+S | screenshot UI |
| Super+E | home folder |

GNOME's default bindings are kept next to these (Super+arrows, Super+Page Up/Down, ...).

## Windows (PowerToys Keyboard Manager)

| Keys | Sends | Does |
|---|---|---|
| Ctrl+Win+`h` / `l` | Win+Left / Right | tile left / right |
| Ctrl+Win+`k` / `j` | Win+Up / Down | maximize / restore |
| Shift+Ctrl+Win+`h` / `l` | Win+Shift+Left / Right | move window to the monitor left / right |
| Shift+Ctrl+Win+`k` / `j` | Win+Shift+Up / Down | stretch to full height / undo (no monitor above/below on Windows) |

The script also frees H/J/K/L from Explorer (Win+H voice typing, Win+K Cast, Ctrl+Win+L Live
Captions). Win+L still locks.

## Apps

- tmux: prefix is Ctrl+Space; bindings in `.config/tmux/cheatsheet.md`
- herdr: mirrors tmux, `.config/herdr/config.toml`. Extras: `prefix+a` / `prefix+shift+a`
  next / previous agent, `prefix+f` nvim file picker in a new pane to the right
- kitty: `.config/kitty/kitty.conf`, `.config/kitty/macos.conf`, `.config/kitty/linux.conf`. `Cmd+E` (macOS) or `Alt+E` (Linux)
  labels the file paths on screen and opens the chosen one in nvim, in a herdr pane to the right
