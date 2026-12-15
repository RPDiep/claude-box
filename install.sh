#!/usr/bin/bash
# Link the claude-box launcher and rebuild timer into $HOME, write the desktop entries,
# route claude:// links to the container and enable the daily rebuild. Safe to re-run.
# Existing real files are moved to <name>.pre-claude-box first.
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
APPS="$HOME/.local/share/applications"

backup() {  # move a real file out of the way; drop an old symlink
    if [[ -L "$1" ]]; then rm -f "$1"
    elif [[ -e "$1" ]]; then mv "$1" "$1.pre-claude-box"; fi
}

link() {  # link <path in this repo> <path relative to $HOME>
    local target="$SRC/$1" dest="$HOME/$2"
    mkdir -p "$(dirname "$dest")"
    if [[ -L "$dest" && "$(readlink "$dest")" == "$target" ]]; then return; fi
    backup "$dest"
    ln -sfn "$target" "$dest"
    echo "linked ~/$2"
}

desktop() {  # desktop <file in applications/>: copy with the launcher's full path filled in
    local dest="$APPS/$1"
    mkdir -p "$APPS"
    [[ -L "$dest" ]] && rm -f "$dest"
    sed "s|@CLAUDE_BOX@|$HOME/.local/bin/claude-box|g" "$SRC/applications/$1" > "$dest.tmp"
    mv "$dest.tmp" "$dest"
    echo "wrote ~/.local/share/applications/$1"
}

link bin/claude-box                    .local/bin/claude-box
link systemd/claude-box-build.service  .config/systemd/user/claude-box-build.service
link systemd/claude-box-build.timer    .config/systemd/user/claude-box-build.timer
# Desktop launchers often lack ~/.local/bin in PATH, hence the full path.
# The window app ID is com.anthropic.Claude, so the main entry carries that name for dock icons.
desktop com.anthropic.Claude.desktop
desktop claude-box-ssh-agent.desktop

update-desktop-database -q "$APPS" 2>/dev/null || true
xdg-mime default com.anthropic.Claude.desktop x-scheme-handler/claude 2>/dev/null || true
systemctl --user daemon-reload
systemctl --user enable --now claude-box-build.timer
