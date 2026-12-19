#!/bin/sh
set -eu
cd "$(dirname "$0")"
for dep in gh unzip systemctl; do
 command -v "$dep" >/dev/null || { echo "Missing $dep"; exit 1; }
done
bin="$HOME/.local/share/ridgeline"
units="$HOME/.config/systemd/user"
mkdir -p "$bin" "$units"
install -m 755 download-ridgeline.sh "$bin/download.sh"
"$bin/download.sh"
cat >"$units/ridgeline-download.service" <<'UNIT'
[Unit]
Description=Download the latest private Ridgeline release

[Service]
Type=oneshot
ExecStart=%h/.local/share/ridgeline/download.sh
UNIT
cat >"$units/ridgeline-download.timer" <<'UNIT'
[Unit]
Description=Check for new Ridgeline builds every hour

[Timer]
OnStartupSec=2min
OnUnitActiveSec=1h

[Install]
WantedBy=timers.target
UNIT
systemctl --user daemon-reload
systemctl --user enable --now ridgeline-download.timer
echo "Hourly downloads enabled in $HOME/Downloads/Ridgeline"
