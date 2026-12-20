#!/bin/sh
set -e
chmod +x .githooks/pre-commit .githooks/post-commit .githooks/post-merge .githooks/post-checkout tools/run_tileset.sh setup_hooks.sh
git config core.hooksPath .githooks
git config merge.rmxp-tileset.name "RMXP per-tile 3-way tileset merge"
git config merge.rmxp-tileset.driver "sh tools/run_tileset.sh --merge %O %A %B"
sh tools/run_tileset.sh --combine
echo "Hooks, merge driver, and Data/Tilesets.rxdata are ready!"
