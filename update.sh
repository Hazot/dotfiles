#!/usr/bin/env bash
# Pull the dotfiles and independent config repos, only when it's safe,
# then link any new dotfiles into ~. Pulls only when:
# repo exists, working tree is clean and on main. Never touches feature branches.
set -uo pipefail

REPOS=(
    "$HOME/dotfiles"
    "$HOME/.config/nvim"
    "$HOME/.config/sioyek"
    "$HOME/Agents/ai-config"
)

AI_CONFIG="$HOME/Agents/ai-config"
ai_config_before=$(git -C "$AI_CONFIG" rev-parse HEAD 2>/dev/null)

for repo in "${REPOS[@]}"; do
    name=${repo/#$HOME/\~}
    if [[ ! -d "$repo/.git" ]]; then
        echo "skip $name: not a git repo"
        continue
    fi
    branch=$(git -C "$repo" symbolic-ref --short HEAD 2>/dev/null)
    if [[ "$branch" != main ]]; then
        echo "skip $name: on ${branch:-detached HEAD}, not main"
        continue
    fi
    if [[ -n "$(git -C "$repo" status --porcelain)" ]]; then
        echo "skip $name: uncommitted changes"
        continue
    fi
    printf 'pull %s: ' "$name"
    git -C "$repo" pull --ff-only --quiet && echo ok || echo "failed (diverged?)"
done

# ai-config renders ~/.claude/CLAUDE.md and links its files: rerun its installer when the
# pull brought new commits. Only changes are shown, not the "already linked" lines.
if [[ -n "$ai_config_before" && "$(git -C "$AI_CONFIG" rev-parse HEAD)" != "$ai_config_before" ]]; then
    echo "ai-config changed, running its installer"
    "$AI_CONFIG/install.sh" | grep -v -E '\((already linked|up to date)\)$|^Shell:|_ai_f' || true
fi

# Link files that new commits added (already linked files are left alone)
"$HOME/dotfiles/install.sh" --link
