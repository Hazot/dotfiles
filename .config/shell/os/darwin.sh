# macOS-only aliases and functions (zsh and bash)

alias files='open'

# alias papers
alias paper='papers'

# update and upgrade packages using brew
updapack() {
    brew update
    brew upgrade

    brew outdated --cask --greedy --verbose
    brew upgrade --cask --greedy
}

# Stay awake with the lid closed: for a command, or until Ctrl-C.
#   awake                    until Ctrl-C or the terminal closes
#   awake make build         while the command runs, then normal sleep again
#   awake --screen [CMD...]  also keep the display from sleeping (caffeinate -d)
# Uses pmset disablesleep, not caffeinate: caffeinate can't stop sleep on lid close.
# A root watcher sets it and restores it when the command's fd 9 closes (the command
# ended, was interrupted, or the terminal closed), so restoring never needs a prompt.
# Something the command leaves running in the background keeps fd 9, and awake, alive.
# Check: pmset -g | grep SleepDisabled shows 1 while awake runs.
awake() {
    local screen=0
    if [[ $1 == --screen ]]; then screen=1; shift; fi
    sudo -v || return
    if [[ $# -eq 0 ]]; then
        echo "Staying awake (lid close ignored$( ((screen)) && echo ", screen kept on")). Ctrl-C to stop."
        set -- sleep 365d
    fi
    ((screen)) && set -- caffeinate -d "$@"
    "$@" 9> >(sudo /bin/sh -c '
        trap "" INT
        trap "exit" HUP TERM
        trap "pmset -a disablesleep 0; echo \"Normal sleep restored.\"" EXIT
        pmset -a disablesleep 1
        cat >/dev/null')
}
