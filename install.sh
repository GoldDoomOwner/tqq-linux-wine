#!/usr/bin/env bash
# Unofficial Linux installer for The Quintessential Tutors (Windows build) using Wine.
# Not affiliated with the app's developers. Downloads everything from official sources:
#   - the app installer from the developer's GitHub releases
#   - the WebView2 Fixed Version runtime from Microsoft
set -euo pipefail

# ---- settings (override with environment variables) -------------------------
WINEPREFIX="${WINEPREFIX:-$HOME/.local/share/tqq-wine}"
APP_INSTALLER_URL="${APP_INSTALLER_URL:-https://github.com/4idiotsdev/tqq-tutoring-desktop/releases/latest/download/The-Quintessential-Tutors-Setup-Windows.exe}"
# Microsoft only lists the most recent Fixed Version runtimes. If this link stops
# working, pick a current x64 .cab from https://developer.microsoft.com/microsoft-edge/webview2/
# and pass it as WEBVIEW2_CAB_URL.
WEBVIEW2_CAB_URL="${WEBVIEW2_CAB_URL:-https://msedge.sf.dl.delivery.mp.microsoft.com/filestreamingservice/files/b92cd7d9-6976-4f34-9708-47e80937c287/Microsoft.WebView2.FixedVersionRuntime.154.0.4258.62.x64.cab}"
SKIP_DOTNET="${SKIP_DOTNET:-0}"

APP_EXE_NAME="The Quintessential Tutors.exe"
APP_DIR_WIN='C:\Program Files (x86)\The Quintessential Tutors'
WV2_ROOT_WIN='C:\WebView2Fixed'
WV2_FLAGS='--no-sandbox --disable-gpu --disable-gpu-compositing --disable-direct-composition --in-process-gpu'

export WINEPREFIX WINEDEBUG="${WINEDEBUG:--all}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/tqq-wine"

say()  { printf '\033[1;35m==>\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "'$1' is not installed. $2"; }
reg()  { wine reg add "$@" /f >/dev/null 2>&1 || die "registry write failed: $*"; }
# Wait for Wine to settle, but don't hang on long-lived background services
# (e.g. .NET's mscorsvw.exe optimizer keeps running for a long time after dotnet48).
settle() { timeout "${1:-90}" wineserver -w 2>/dev/null || true; }

# ---- 1. requirements -------------------------------------------------------
need wine       "Install Wine 9 or newer (tested with WineHQ stable 11.0): https://gitlab.winehq.org/wine/wine/-/wikis/Download"
need winetricks "e.g. 'sudo apt install winetricks' or see https://github.com/Winetricks/winetricks"
need cabextract "e.g. 'sudo apt install cabextract'"
need curl       "e.g. 'sudo apt install curl'"
say "Using $(wine --version) with prefix $WINEPREFIX"
mkdir -p "$CACHE"

# ---- 2. Wine prefix + .NET Framework 4.8 ----------------------------------
if [ ! -f "$WINEPREFIX/system.reg" ]; then
  say "Creating Wine prefix (64-bit)"
  WINEARCH=win64 wineboot -i
  settle
fi
if [ "$SKIP_DOTNET" != 1 ] && ! grep -q '^dotnet48' "$WINEPREFIX/winetricks.log" 2>/dev/null; then
  say "Installing .NET Framework 4.8 via winetricks (this takes a while; accept the Microsoft dialogs)"
  winetricks -q dotnet48
fi
winetricks -q win10 >/dev/null
settle

# ---- 3. the app ------------------------------------------------------------
APP_DIR_UNIX="$(winepath -u "$APP_DIR_WIN" 2>/dev/null)"
if [ ! -f "$APP_DIR_UNIX/$APP_EXE_NAME" ]; then
  say "Downloading the app installer"
  curl -fL --progress-bar -o "$CACHE/tqq-setup.exe" "$APP_INSTALLER_URL"
  say "Running the app installer"
  wine "$CACHE/tqq-setup.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP- || true
  settle 300
  [ -f "$APP_DIR_UNIX/$APP_EXE_NAME" ] || die "app not found after install; try running $CACHE/tqq-setup.exe with wine manually"
else
  say "App already installed, skipping"
fi

# ---- 4. WebView2 Fixed Version runtime -------------------------------------
CAB_NAME="$(basename "$WEBVIEW2_CAB_URL")"
WV2_NAME="${CAB_NAME%.cab}"
WV2_ROOT_UNIX="$WINEPREFIX/drive_c/WebView2Fixed"
if [ ! -f "$WV2_ROOT_UNIX/$WV2_NAME/msedgewebview2.exe" ]; then
  say "Downloading WebView2 runtime ($CAB_NAME) from Microsoft"
  curl -fL --progress-bar -o "$CACHE/$CAB_NAME" "$WEBVIEW2_CAB_URL"
  mkdir -p "$WV2_ROOT_UNIX"
  cabextract -q -d "$WV2_ROOT_UNIX" "$CACHE/$CAB_NAME" 2>/dev/null || true
  [ -f "$WV2_ROOT_UNIX/$WV2_NAME/msedgewebview2.exe" ] || die "WebView2 extraction failed"
  rm -f "$CACHE/$CAB_NAME"
fi

# ---- 5. registry fixes -----------------------------------------------------
say "Applying WebView2 fixes"
POL='HKCU\Software\Policies\Microsoft\Edge\WebView2'
# Point the app at the fixed runtime (fixes "Couldn't find a compatible WebView2 Runtime").
reg "$POL\BrowserExecutableFolder"    /v "$APP_EXE_NAME" /t REG_SZ /d "$WV2_ROOT_WIN\\$WV2_NAME"
# Software rendering; Wine has no DirectComposition.
reg "$POL\AdditionalBrowserArguments" /v "$APP_EXE_NAME" /t REG_SZ /d "$WV2_FLAGS"
# Report Windows 7 to WebView2 only. Without this it hangs for ~15 s and aborts (black window).
reg 'HKCU\Software\Wine\AppDefaults\msedgewebview2.exe' /v Version /t REG_SZ /d win7
reg 'HKCU\Software\Wine\AppDefaults\msedgewebview2.exe\DllOverrides' /v dcomp /t REG_SZ /d ''

# ---- 6. launcher -----------------------------------------------------------
say "Creating launcher"
BIN="$HOME/.local/bin/the-quintessential-tutors"
mkdir -p "$(dirname "$BIN")" "$HOME/.local/share/applications"
cat > "$BIN" <<EOF
#!/usr/bin/env bash
export WINEPREFIX="$WINEPREFIX" WINEDEBUG="\${WINEDEBUG:--all}"
cd "$APP_DIR_UNIX"
exec wine "$APP_DIR_WIN\\$APP_EXE_NAME" "\$@"
EOF
chmod +x "$BIN"
cat > "$HOME/.local/share/applications/tqq-wine.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=The Quintessential Tutors (Wine)
Comment=Unofficial Linux launcher via Wine
Exec=$BIN
Icon=applications-education
Categories=Education;
StartupWMClass=the quintessential tutors.exe
EOF
update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true

say "Done. Start it from your app menu or run: the-quintessential-tutors"
