#!/bin/bash
# Restore the original InControl.dll of Blacksad: Under the Skin.
set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
default_game="$HOME/Library/Application Support/Steam/steamapps/common/Blacksad - Under the skin"
game_dir="${1:-$default_game}"
managed="$game_dir/Blacksad.app/Contents/Resources/Data/Managed"
dll="$managed/InControl.dll"
backup="$managed/InControl.dll.orig"

if [ ! -f "$backup" ]; then
    echo "No backup found in: $managed"
    echo "Verify game files in Steam instead, it restores the original."
    exit 1
fi

if pgrep -f "Blacksad.app/Contents/MacOS" >/dev/null; then
    echo "Close the game first."
    exit 1
fi

# After a game update Steam may have replaced the patched file already.
if ! perl "$script_dir/patch/patch_strings.pl" --check "$dll"; then
    rm "$backup"
    echo "InControl.dll is not patched (game updated?). Removed the old backup."
    exit 0
fi

mv "$backup" "$dll"
echo "Original InControl.dll restored."
