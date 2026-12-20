#!/bin/sh
set -e

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    RUBY_BIN="$REPO_ROOT/tools/ruby-win/bin/ruby.exe"
    ;;
  *)
    if command -v ruby >/dev/null 2>&1; then
      RUBY_BIN="$(command -v ruby)"
    else
      echo "Error: Ruby not found." >&2
      exit 1
    fi
    ;;
esac

"$RUBY_BIN" --disable-gems "$REPO_ROOT/tools/tileset_tool.rb" "$@"
