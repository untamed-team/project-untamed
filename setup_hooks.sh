#!/bin/sh
set -e
git config core.hooksPath .githooks
bash tools/run_tileset.sh --combine
echo "Hooks enabled and Data/Tilesets.rxdata rebuilt!"
