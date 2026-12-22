#!/bin/bash
# Adds "Apple ][ Clock Screen Saver Settings", with its icon, to the app launcher. Undo: ./install-launcher.sh --remove
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
data=${XDG_DATA_HOME:-$HOME/.local/share}
icon=$data/icons/hicolor/scalable/apps/apple2-clock.svg
entry=$data/applications/apple2-clock-settings.desktop
if [[ ${1:-} == --remove ]]; then rm -f "$icon" "$entry"; exit; fi
install -Dm644 "$here/icon.svg" "$icon"
mkdir -p "$data/applications"
cat >"$entry" <<END
[Desktop Entry]
Type=Application
Name=Apple ][ Clock Screen Saver Settings
Comment=Configure the Apple ][ Clock Screen Saver
Exec=omarchy-shell apple2clock settings
Icon=$icon
Categories=Settings;
Keywords=screensaver;clock;
END
