#!/usr/bin/env bash
# Removes everything install.sh created: the Wine prefix (app, data, WebView2), the launcher and the download cache.
set -euo pipefail
WINEPREFIX="${WINEPREFIX:-$HOME/.local/share/tqq-wine}"

echo "This deletes $WINEPREFIX, including your local app data and study history."
read -r -p "Continue? [y/N] " ok
[ "$ok" = y ] || [ "$ok" = Y ] || { echo "Cancelled."; exit 0; }

WINEPREFIX="$WINEPREFIX" wineserver -k 2>/dev/null || true
rm -rf "$WINEPREFIX" "${XDG_CACHE_HOME:-$HOME/.cache}/tqq-wine"
rm -f "$HOME/.local/bin/the-quintessential-tutors" "$HOME/.local/share/applications/tqq-wine.desktop"
update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
echo "Removed."
