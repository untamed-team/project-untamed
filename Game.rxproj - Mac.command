#!/bin/bash

cd "$(dirname "$0")" || exit

export GEM_HOME="$PWD/Essentials-Unpackd/vendor"
export GEM_PATH="$PWD/Essentials-Unpackd/vendor"

arch -x86_64 /usr/bin/ruby -I"./Essentials-Unpackd/lib" "./Essentials-Unpackd/bin/unpackd" --combine --project "." --files tilesets

echo ""
read -p "Done! You can now launch the project in RPG Maker."