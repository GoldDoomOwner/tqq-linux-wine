# The Quintessential Tutors on Linux (Wine)

An **unofficial** script that runs the Windows build of [The Quintessential Tutors](https://4idiotsdev.github.io/tqq-tutoring-desktop/) on Linux with Wine, until the official `.deb` / `.run` packages are released.

This repo contains no app files and no Microsoft files. The script downloads:
- the app installer from the [official GitHub releases](https://github.com/4idiotsdev/tqq-tutoring-desktop/releases)
- the WebView2 Fixed Version runtime from [Microsoft](https://developer.microsoft.com/microsoft-edge/webview2/)

Not affiliated with or endorsed by the app's developers.

## Install

Requirements: 64-bit x86 Linux, Wine 9+ (tested with WineHQ stable 11.0 on Ubuntu 24.04), `winetricks`, `cabextract`, `curl`.

```bash
git clone https://github.com/GoldDoomOwner/tqq-linux-wine.git
cd tqq-linux-wine
./install.sh
```

If anything is missing, the script detects your distro and offers to install it:

| Distro | Packages it installs |
|---|---|
| **Arch**, Manjaro, EndeavourOS, CachyOS, Garuda | `sudo pacman -S --needed wine winetricks cabextract curl` |
| Debian, Ubuntu, Mint, Pop!_OS | `sudo apt install wine winetricks cabextract curl` |
| Fedora | `sudo dnf install wine winetricks cabextract curl` |
| openSUSE | `sudo zypper install wine winetricks cabextract curl` |

**Arch users:** Wine lives in the `[multilib]` repo. If it isn't enabled, the script stops and tells you how: uncomment both `[multilib]` lines in `/etc/pacman.conf`, then run `sudo pacman -Syu`.

**Debian 12 / older Ubuntu:** the distro's Wine is older than 9. Install a current Wine from [WineHQ](https://gitlab.winehq.org/wine/wine/-/wikis/Download) instead.

This needs roughly 3 GB of disk space and takes a while, mostly installing .NET Framework 4.8. Accept the Microsoft dialogs that winetricks shows.

Then open **The Quintessential Tutors (Wine)** from your app menu, or run `the-quintessential-tutors`.

Everything goes into its own Wine prefix at `~/.local/share/tqq-wine`. Change it with `WINEPREFIX=/some/path ./install.sh`.

To remove it all: `./uninstall.sh`. This also deletes your local app data.

## What the script fixes

The app is a Python app whose window is drawn by Microsoft Edge **WebView2**. Out of the box under Wine it fails in two ways:

| Symptom | Cause | Fix applied |
|---|---|---|
| `Couldn't find a compatible Webview2 Runtime installation` | The WebView2 loader can't locate the runtime under Wine | Fixed Version runtime unpacked to `C:\WebView2Fixed`, with the app pointed at it via the `BrowserExecutableFolder` policy key |
| Black window; WebView2 processes exit after ~15 s | Recent WebView2 hangs and aborts on Windows APIs Wine lacks | Wine reports **Windows 7** to `msedgewebview2.exe` only (`AppDefaults`), plus software rendering flags and `dcomp` disabled |

Registry keys set (all under `HKCU`):

```
Software\Policies\Microsoft\Edge\WebView2\BrowserExecutableFolder     "The Quintessential Tutors.exe" = C:\WebView2Fixed\<runtime>
Software\Policies\Microsoft\Edge\WebView2\AdditionalBrowserArguments  "The Quintessential Tutors.exe" = --no-sandbox --disable-gpu --disable-gpu-compositing --disable-direct-composition --in-process-gpu
Software\Wine\AppDefaults\msedgewebview2.exe                          Version = win7
Software\Wine\AppDefaults\msedgewebview2.exe\DllOverrides             dcomp = (disabled)
```

## Known issues

- **Explainer videos are not supported.** The app renders them with a separate Edge/Chromium browser. Under Wine 11, full Edge (158), Chromium 161 and Chromium 109 all fail to render headlessly, so this feature won't work. The rest of the app is unaffected. Installing a *Linux* Chromium doesn't help, because the Windows app can't use it.
- **Invisible mouse cursor when the window is maximized.** Un-maximize the window and the cursor comes back.
- **Tested so far:** sign-in, main menu, Study & Chat and Language Class on Ubuntu 24.04. Arch, Fedora and openSUSE support is written but untested. Voice calls (microphone) and video import (yt-dlp/FFmpeg) are also untested. Please open an issue saying what works and what doesn't.
- **The WebView2 download link may expire.** Microsoft only lists recent Fixed Version builds. If the download fails, copy a current **x64** `.cab` link from Microsoft's WebView2 page and run:
  `WEBVIEW2_CAB_URL=<link> ./install.sh`
  WebView2 154 and 158 have both been tested with the Windows 7 workaround.

## Options

| Variable | Default | Purpose |
|---|---|---|
| `WINEPREFIX` | `~/.local/share/tqq-wine` | Where Wine, the app and its data live |
| `WEBVIEW2_CAB_URL` | WebView2 154 x64 from Microsoft | Use a different WebView2 Fixed Version runtime |
| `APP_INSTALLER_URL` | latest GitHub release | Install a specific app version |
| `SKIP_DOTNET` | `0` | Set to `1` to skip installing .NET Framework 4.8 (untested) |
| `AUTO_DEPS` | `0` | Set to `1` to install missing packages without asking |
| `NO_DEPS` | `0` | Set to `1` to never install packages (just print the command) |

## License

Scripts and docs: MIT (see `LICENSE`). The app, WebView2 and .NET belong to their respective owners and come under their own licenses.
