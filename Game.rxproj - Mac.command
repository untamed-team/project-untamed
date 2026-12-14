#!/bin/bash

cd "$(dirname "$0")" || exit

export GEM_HOME="$PWD/Essentials-Unpackd/vendor"
export GEM_PATH="$PWD/Essentials-Unpackd/vendor"

ruby -I"./Essentials-Unpackd/lib" "./Essentials-Unpackd/bin/unpackd" --combine --project "." --files tilesets

echo ""
read -p "Done! Press Enter to close..."


# Launch Game.rxproj using the Wine environment's default Windows program (RPG Maker XP)
#wine start Game.rxproj