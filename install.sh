#!/bin/bash
# Install the Xbox controller fix for Blacksad: Under the Skin (Steam, macOS).
set -euo pipefail

ORIG_SHA="33c7bd4cf900aecb4c6f085c6228926ee648272cd4589ea9936de8a67c601667"
PATCHED_SHA="3776781ca7655673a73776085eb77ade7193b1988ea8d7efb633126d3cc33976"

script_dir="$(cd "$(dirname "$0")" && pwd)"
full_patch="$script_dir/patch/InControl.bsdiff"
strings_patch="$script_dir/patch/patch_strings.pl"
default_game="$HOME/Library/Application Support/Steam/steamapps/common/Blacksad - Under the skin"
game_dir="${1:-$default_game}"
managed="$game_dir/Blacksad.app/Contents/Resources/Data/Managed"
dll="$managed/InControl.dll"
backup="$managed/InControl.dll.orig"

sha_of() {
    shasum -a 256 "$1" | cut -d ' ' -f 1
}

if [ ! -f "$dll" ]; then
    echo "Game not found: $game_dir"
    echo "Pass the game folder as an argument:"
    echo "  bash install.sh \"/path/to/steamapps/common/Blacksad - Under the skin\""
    exit 1
fi

if pgrep -f "Blacksad.app/Contents/MacOS" >/dev/null; then
    echo "Close the game first."
    exit 1
fi

if perl "$strings_patch" --check "$dll"; then
    echo "Already installed."
    exit 0
fi

current_sha="$(sha_of "$dll")"

tmp_dll="$(mktemp)"
trap 'rm -f "$tmp_dll"' EXIT

if [ "$current_sha" = "$ORIG_SHA" ]; then
    # Known version: full patch with the fix for very short presses.
    if ! bspatch "$dll" "$tmp_dll" "$full_patch"; then
        echo "Patch failed, nothing changed."
        exit 1
    fi
    if [ "$(sha_of "$tmp_dll")" != "$PATCHED_SHA" ]; then
        echo "Patch result does not match, nothing changed."
        exit 1
    fi
    mode="full"
else
    # Unknown version: replace only the device name strings.
    if ! perl "$strings_patch" "$dll" "$tmp_dll"; then
        echo "This InControl.dll version is not supported, nothing changed."
        exit 1
    fi
    mode="strings only"
fi

# Copy next to the game file first, then swap in one step.
new_dll="$managed/InControl.dll.new"
cp "$tmp_dll" "$new_dll"
cp -p "$dll" "$backup"
mv "$new_dll" "$dll"
echo "Done ($mode). Original saved as InControl.dll.orig"
echo "Now turn off Steam Input for Xbox controllers (see README)."
