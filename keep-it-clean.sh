#!/bin/bash
#
# keep-it-clean: Self-Cleaning Folder (macOS)
#
# Creates the folder "Self-Cleaning Folder" in your home folder, with a shortcut
# on the Desktop. Everything placed in it is deleted FOR GOOD (without going to
# the Trash) when you restart your Mac or log back in to your account.
#
# Usage:
#   bash keep-it-clean.sh              installs
#   bash keep-it-clean.sh uninstall    removes the automatic cleanup
#
# The cleanup is done by a LaunchAgent (~/Library/LaunchAgents), which macOS
# runs every time you log in to your account.

set -euo pipefail

FOLDER_NAME="Self-Cleaning Folder"
FOLDER="$HOME/$FOLDER_NAME"
SHORTCUT="$HOME/Desktop/$FOLDER_NAME"
LABEL="com.user.keep-it-clean"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
DOMAIN="gui/$(id -u)"

if [ "$(uname)" != "Darwin" ]; then
    echo "This script only works on macOS." >&2
    exit 1
fi

# Escapes special XML characters in the folder path.
xml_escape() {
    printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

install() {
    mkdir -p "$FOLDER"

    if [ -L "$SHORTCUT" ]; then
        rm "$SHORTCUT"
    fi
    if [ -e "$SHORTCUT" ]; then
        echo "Warning: something already exists at \"$SHORTCUT\"; the Desktop shortcut was not created."
    else
        ln -s "$FOLDER" "$SHORTCUT"
    fi

    mkdir -p "$(dirname "$PLIST")"
    cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/bin/find</string>
        <string>$(xml_escape "$FOLDER")</string>
        <string>-mindepth</string>
        <string>1</string>
        <string>-delete</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
</dict>
</plist>
EOF
    plutil -lint "$PLIST" >/dev/null

    # Unload an old version, if there is one. Deliberately not loaded now:
    # loading it would run the cleanup right away. macOS loads it by itself
    # at the next login.
    launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true

    echo "Done!"
    echo "  Folder:   $FOLDER"
    echo "  Shortcut: $SHORTCUT"
    echo "Everything in the folder will be deleted FOR GOOD starting with the next restart."
}

uninstall() {
    launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
    rm -f "$PLIST"
    if [ -L "$SHORTCUT" ]; then
        rm "$SHORTCUT"
    fi
    echo "Automatic cleanup removed."
    echo "The folder \"$FOLDER\" was kept, along with whatever is inside it; delete it if you like."
}

case "${1:-install}" in
    install) install ;;
    uninstall) uninstall ;;
    *)
        echo "Usage: bash $0 [install|uninstall]" >&2
        exit 1
        ;;
esac
