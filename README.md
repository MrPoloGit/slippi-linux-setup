# Slippi Launcher - Ubuntu Setup

A one-shot script to install [Slippi Launcher](https://slippi.gg/) (Super Smash Bros. Melee rollback netcode) on Ubuntu/Debian-based Linux systems, complete with a proper desktop icon you can pin to your dock.

Slippi ships as an AppImage on Linux, which normally means:
- No package manager integration (no app menu entry, no icon)
- A common Chromium sandboxing crash on first launch
- FUSE being required but not always installed by default

This script handles all of that automatically, on Ubuntu and several other major distros.

## Supported distros

The script auto-detects your package manager and installs the correct FUSE package for it:

| Distro family              | Package manager | FUSE package installed |
|-----------------------------|------------------|-------------------------|
| Ubuntu / Debian / Mint / Pop!_OS | `apt`      | `libfuse2` (falls back to `libfuse2t64` on newer Ubuntu) |
| Fedora / RHEL / CentOS       | `dnf` (or `yum`) | `fuse-libs`            |
| Arch / Manjaro / EndeavourOS | `pacman`         | `fuse2`                |
| openSUSE                    | `zypper`         | `libfuse2`              |

Everything else the script does (copying the AppImage, extracting the icon, creating the `.desktop` launcher) uses the freedesktop.org standard directories (`~/.local/share/applications`, `~/.local/share/icons`), so it works identically across GNOME, KDE, XFCE, Cinnamon, and other desktop environments - not just Ubuntu's default GNOME.

If your distro uses a package manager not listed above, the script will skip the FUSE install step and print a warning, but will still install the AppImage, icon, and desktop entry - you'll just need to install FUSE2 manually first.

## Requirements

- A Linux distro from the supported list above (or any distro, with FUSE2 installed manually)
- `sudo` access (only needed to install the FUSE package if it's missing)
- The Slippi Launcher AppImage, downloaded from [slippi.gg](https://slippi.gg/) (the site auto-detects Linux and offers the right file)

## Usage

1. Download the AppImage from [slippi.gg](https://slippi.gg/). It'll usually land in `~/Downloads` as something like `Slippi-Launcher-2.15.0-x86_64.AppImage`.

2. Clone this repo (or just download `setup-slippi.sh`):
   ```bash
   git clone https://github.com/YOUR_USERNAME/slippi-ubuntu-setup.git
   cd slippi-ubuntu-setup
   ```

3. Run the script, pointing it at the AppImage:
   ```bash
   chmod +x setup-slippi.sh
   ./setup-slippi.sh ~/Downloads/Slippi-Launcher-2.15.0-x86_64.AppImage
   ```

   If you don't pass a path, the script will try to auto-detect a `Slippi-Launcher*.AppImage` file in your current directory or in `~/Downloads`.

4. Open your app launcher (Activities/App menu), search for **Slippi Launcher**, and pin it to your dock/favorites.

That's it - Slippi Launcher will now open like any normal installed app, icon and all.

## What the script does

1. Detects your package manager (`apt`, `dnf`/`yum`, `pacman`, or `zypper`) and installs the matching FUSE package, which AppImages need to run.
2. Copies the AppImage into `~/Applications` and marks it executable.
3. Extracts the app icon bundled inside the AppImage and installs it to `~/.local/share/icons`.
4. Creates a `.desktop` launcher at `~/.local/share/applications/slippi-launcher.desktop`, pre-configured to launch with `--no-sandbox` (see below).
5. Refreshes the desktop database so the app shows up immediately in your app menu.

## About `--no-sandbox`

Slippi Launcher is an Electron app, and on many Ubuntu setups it fails to start with:

```
[FATAL:setuid_sandbox_host.cc(163)] The SUID sandbox helper binary was found, but is not configured correctly.
```

This happens because the AppImage extracts to a temp directory at runtime, and Chromium's internal sandbox helper needs to be owned by `root` with specific permissions to enable full sandboxing - which isn't the case inside a user-mounted AppImage. The standard, widely-used workaround is launching with `--no-sandbox`, which this script bakes into the desktop entry automatically. It doesn't affect your system's security - it just disables Chromium's own internal process sandbox for this one app.

## Updating Slippi Launcher

When a new version comes out, just download the new AppImage and re-run the script with the new file path. It'll overwrite the old copy in `~/Applications` and refresh the icon/desktop entry.

## Uninstalling

```bash
rm ~/Applications/Slippi-Launcher-*.AppImage
rm ~/.local/share/icons/slippi-launcher.png
rm ~/.local/share/applications/slippi-launcher.desktop
update-desktop-database ~/.local/share/applications/
```

## Troubleshooting

- **Icon doesn't show up right away** - log out and back in, or (on X11 sessions only) run `killall gnome-shell` to force GNOME/desktop caches to refresh.
- **`libfuse2` fails to install on Ubuntu** - on Ubuntu 22.04+ it may be named `libfuse2t64`; the script tries both automatically.
- **Still crashes on launch** - try running the AppImage directly from a terminal with `--no-sandbox` to see the full error output:
  ```bash
  ~/Applications/Slippi-Launcher-*.AppImage --no-sandbox
  ```
- **Fedora/RHEL: Dolphin fails to open with a `libgio` or `g_module_open_full` error** - this happens because Fedora's system `libgio` is newer than what the bundled AppImage expects. A known workaround is to launch the netplay Dolphin binary with `LD_PRELOAD` pointed at your system's `libgmodule`:
  ```bash
  LD_PRELOAD=/lib64/libgmodule-2.0.so "$HOME/.config/Slippi Launcher/netplay/Slippi_Online-x86_64.AppImage"
  ```
  You can find the exact path Slippi Launcher tries to use in its own logs (look for a line like `Launching dolphin at path: ...`).

## Disclaimer

This script only installs the official Slippi Launcher AppImage from the project's own distribution. It doesn't provide game ISOs - you'll need your own legally-obtained copy of Melee to use with it.