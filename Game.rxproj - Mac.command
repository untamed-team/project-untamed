#!/bin/zsh

# Move into the folder where this script is located (crucial when double-clicking in Finder)
cd "$(dirname "$0")"

# Combine tileset YAML files into Tilesets.rxdata (Wine automatically waits until finished)
wine unpackd.exe --combine --files tilesets

# Launch Game.rxproj using the Wine environment's default Windows program (RPG Maker XP)
wine start Game.rxproj