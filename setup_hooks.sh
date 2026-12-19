#!/bin/sh
set -e
chmod +x .githooks/pre-commit .githooks/post-merge .githooks/post-checkout tools/run_tileset.sh setup_hooks.sh
git config core.hooksPath .githooks
sh tools/run_tileset.sh --combine
echo "Hooks enabled and Data/Tilesets.rxdata rebuilt!"