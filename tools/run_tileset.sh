#!/bin/sh
set -e

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

# Use bundled portable Ruby on Windows; fall back to system/Homebrew Ruby on macOS/Linux
if [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" || "$OSTYPE" == "win32" ]]; then
  RUBY_BIN="$REPO_ROOT/tools/ruby-win/bin/ruby.exe"
elif command -v ruby >/dev/null 2>&1; then
  RUBY_BIN="$(command -v ruby)"
else
  echo "Error: Ruby not found." >&2
  exit 1
fi

"$RUBY_BIN" "$REPO_ROOT/tools/tileset_tool.rb" "$1"
