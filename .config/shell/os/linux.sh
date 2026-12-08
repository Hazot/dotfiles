# Linux-only aliases and functions (zsh and bash)

# GNU ls extras
alias ll="ls -lAh --group-directories-first --color=auto"
alias l="ls -ClF --group-directories-first --color=auto"
alias dir="dir --color=auto"
alias vdir="vdir --color=auto"
alias grep="grep --color=auto"

# Alias for ls that hides auxiliary LaTeX files
alias lst="ls -lh -I '*.aux' -I '*.bbl' -I '*.blg' -I '*.fdb_latexmk' -I '*.fls' -I '*.log' -I '*.out' -I '*.thm' -I '*.synctex.gz' --group-directories-first"

alias free='free -m'

# Debian/Ubuntu package names
if ! (
    unalias fd 2>/dev/null
    command -v fd >/dev/null 2>&1
) && command -v fdfind >/dev/null 2>&1; then
    alias fd="fdfind --no-ignore"
fi
command -v bat >/dev/null 2>&1 || ! command -v batcat >/dev/null 2>&1 || alias bat="batcat"

# File explorer
command -v gio >/dev/null 2>&1 && alias files='gio open'

# update and upgrade packages for ubuntu
updapack() {
    sudo apt update
    APT_PAGER=cat apt list --upgradable
    sudo apt upgrade -y
}

# Stay awake with the lid closed: for a command, or until Ctrl-C.
# The screen still blanks and locks when idle, which doesn't stop anything running.
# --screen also keeps it on and unlocked while idle (the laptop panel still turns off with the lid closed).
# Check: /sys/power/suspend_stats/success must not change while awake runs.
awake() {
    local screen=0
    if [[ $1 == --screen ]]; then screen=1; shift; fi
    local why="awake${*:+: $*}"
    if ! (($#)); then
        echo "Staying awake (lid close ignored$( ((screen)) && echo ", screen kept on")). Ctrl-C to stop."
        set -- sleep infinity
    fi
    local cmd=(systemd-inhibit --what=sleep:idle:handle-lid-switch --why="$why" "$@")
    ((screen)) && cmd=(gnome-session-inhibit --inhibit=idle --reason="$why" "${cmd[@]}")
    "${cmd[@]}"
}
