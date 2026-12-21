#!/bin/sh
set -eu
cd "$(dirname "$0")"
command -v gh >/dev/null || { echo "Install GitHub CLI first with sudo apt install gh"; exit 1; }
gh auth status --hostname github.com >/dev/null 2>&1 || gh auth login --hostname github.com --web
data="${XDG_DATA_HOME:-$HOME/.local/share}"
install -Dm755 RidgelineLauncher "$data/Ridgeline/RidgelineLauncher"
mkdir -p "$data/applications"
cat >"$data/applications/ridgeline.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Ridgeline
Comment=Check for updates and play Ridgeline
Icon=applications-games
Exec="$data/Ridgeline/RidgelineLauncher"
Terminal=true
Categories=Game;StrategyGame;
DESKTOP
echo "Installed. Find Ridgeline in the Games menu."
exec "$data/Ridgeline/RidgelineLauncher" "$@"
