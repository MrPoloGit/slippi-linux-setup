#!/usr/bin/env bash
#
# setup-slippi.sh
# Installs Slippi Launcher (AppImage) as a proper desktop app on Ubuntu/Debian-based systems.
#
# Usage:
#   ./setup-slippi.sh /path/to/Slippi-Launcher-X.X.X-x86_64.AppImage
#
# If no path is given, the script looks for a Slippi-Launcher*.AppImage
# in the current directory and in ~/Downloads.

set -euo pipefail

APP_NAME="Slippi Launcher"
INSTALL_DIR="$HOME/Applications"
ICON_DIR="$HOME/.local/share/icons"
DESKTOP_DIR="$HOME/.local/share/applications"
DESKTOP_FILE="$DESKTOP_DIR/slippi-launcher.desktop"

echo "== Slippi Launcher Ubuntu Setup =="

# ---------------------------------------------------------------------------
# 1. Locate the AppImage
# ---------------------------------------------------------------------------
APPIMAGE_PATH="${1:-}"

if [[ -z "$APPIMAGE_PATH" ]]; then
    echo "No path given, searching for a Slippi Launcher AppImage..."
    CANDIDATE=$(find "$(pwd)" "$HOME/Downloads" -maxdepth 1 -iname "Slippi-Launcher*.AppImage" 2>/dev/null | head -n 1 || true)
    if [[ -z "$CANDIDATE" ]]; then
        echo "Error: no AppImage found. Download it from https://slippi.gg/ and pass its path as an argument:"
        echo "  ./setup-slippi.sh /path/to/Slippi-Launcher-X.X.X-x86_64.AppImage"
        exit 1
    fi
    APPIMAGE_PATH="$CANDIDATE"
fi

if [[ ! -f "$APPIMAGE_PATH" ]]; then
    echo "Error: file not found: $APPIMAGE_PATH"
    exit 1
fi

echo "Using AppImage: $APPIMAGE_PATH"

# ---------------------------------------------------------------------------
# 2. Ensure FUSE is installed (required to run AppImages)
# ---------------------------------------------------------------------------
# AppImages need libfuse2 (FUSE2) to mount themselves at runtime. The package
# name and manager differ across distros, so we detect both and install
# accordingly. Supported: Debian/Ubuntu (apt), Fedora/RHEL/CentOS (dnf),
# Arch/Manjaro (pacman), openSUSE (zypper).

echo "Checking for FUSE..."

fuse_present() {
    # Returns 0 (true) if some form of libfuse2/fuse2 is already installed.
    if command -v dpkg >/dev/null 2>&1; then
        dpkg -s libfuse2 >/dev/null 2>&1 || dpkg -s libfuse2t64 >/dev/null 2>&1
    elif command -v rpm >/dev/null 2>&1; then
        rpm -q fuse-libs >/dev/null 2>&1
    elif command -v pacman >/dev/null 2>&1; then
        pacman -Qi fuse2 >/dev/null 2>&1
    else
        # Unknown package system: assume not present so we at least try.
        return 1
    fi
}

install_fuse() {
    if command -v apt >/dev/null 2>&1; then
        echo "Detected apt (Debian/Ubuntu). Installing libfuse2..."
        if ! sudo apt install -y libfuse2 2>/dev/null; then
            sudo apt install -y libfuse2t64
        fi
    elif command -v dnf >/dev/null 2>&1; then
        echo "Detected dnf (Fedora/RHEL/CentOS). Installing fuse-libs..."
        sudo dnf install -y fuse-libs
    elif command -v yum >/dev/null 2>&1; then
        echo "Detected yum (older RHEL/CentOS). Installing fuse-libs..."
        sudo yum install -y fuse-libs
    elif command -v pacman >/dev/null 2>&1; then
        echo "Detected pacman (Arch/Manjaro). Installing fuse2..."
        sudo pacman -S --noconfirm fuse2
    elif command -v zypper >/dev/null 2>&1; then
        echo "Detected zypper (openSUSE). Installing libfuse2..."
        sudo zypper install -y libfuse2
    else
        echo "Warning: couldn't detect a supported package manager (apt/dnf/yum/pacman/zypper)."
        echo "Please install FUSE2 manually for your distro, then re-run this script."
        echo "The AppImage itself will still be installed below."
    fi
}

if fuse_present; then
    echo "FUSE already installed."
else
    echo "FUSE not found, installing (requires sudo)..."
    install_fuse
fi

# ---------------------------------------------------------------------------
# 3. Move the AppImage into place and make it executable
# ---------------------------------------------------------------------------
mkdir -p "$INSTALL_DIR"
FILENAME=$(basename "$APPIMAGE_PATH")
FINAL_PATH="$INSTALL_DIR/$FILENAME"

if [[ "$APPIMAGE_PATH" != "$FINAL_PATH" ]]; then
    echo "Copying AppImage to $FINAL_PATH"
    cp "$APPIMAGE_PATH" "$FINAL_PATH"
fi

chmod +x "$FINAL_PATH"

# ---------------------------------------------------------------------------
# 4. Extract the icon set from the AppImage
# ---------------------------------------------------------------------------
echo "Extracting icon..."
WORK_DIR=$(mktemp -d)
pushd "$WORK_DIR" >/dev/null
"$FINAL_PATH" --appimage-extract >/dev/null

ICON_SRC="$WORK_DIR/squashfs-root/usr/share/icons/hicolor/512x512/apps/slippi-launcher.png"
if [[ ! -f "$ICON_SRC" ]]; then
    # Fall back to whatever icon it shipped at the top level, or any size found
    ICON_SRC=$(find "$WORK_DIR/squashfs-root" -iname "slippi-launcher.png" | sort -r | head -n 1 || true)
fi

mkdir -p "$ICON_DIR"
if [[ -n "$ICON_SRC" && -f "$ICON_SRC" ]]; then
    cp "$ICON_SRC" "$ICON_DIR/slippi-launcher.png"
    echo "Icon installed to $ICON_DIR/slippi-launcher.png"
else
    echo "Warning: couldn't find a bundled icon. The desktop entry will use a generic icon."
fi

popd >/dev/null
rm -rf "$WORK_DIR"

# ---------------------------------------------------------------------------
# 5. Create the .desktop entry
# ---------------------------------------------------------------------------
mkdir -p "$DESKTOP_DIR"
cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Name=$APP_NAME
Comment=Melee rollback netcode launcher
Exec=$FINAL_PATH --no-sandbox
Icon=$ICON_DIR/slippi-launcher.png
Terminal=false
Type=Application
Categories=Game;
EOF

chmod +x "$DESKTOP_FILE"

# ---------------------------------------------------------------------------
# 6. Refresh desktop database
# ---------------------------------------------------------------------------
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$DESKTOP_DIR"
fi

echo ""
echo "== Done! =="
echo "Slippi Launcher installed at: $FINAL_PATH"
echo "Desktop entry created at:     $DESKTOP_FILE"
echo ""
echo "Open your app menu, search for 'Slippi Launcher', and pin it to your dock/favorites."
echo "(Requires a --no-sandbox launch flag due to a common Electron/Chromium sandboxing issue on Linux; this is already baked into the desktop entry.)"
echo ""
echo "Note (Fedora/RHEL only): if launching the in-app Dolphin fails with an error"
echo "about 'libgio' or 'g_module_open_full', your system's libgio is newer than"
echo "what the bundled AppImage expects. See the README's Troubleshooting section"
echo "for the LD_PRELOAD workaround."
