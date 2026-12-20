#!/bin/sh
set -e

CALLER_PWD="$PWD"
REPO_ROOT="$(git rev-parse --show-toplevel)"

resolve_path() {
  case "$1" in
    /*|[A-Za-z]:/*|[A-Za-z]:\\*) printf '%s\n' "$1" ;;
    *) printf '%s/%s\n' "$CALLER_PWD" "$1" ;;
  esac
}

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

if [ "$1" = "--merge" ] && [ "$#" -ge 4 ]; then
  BASE_P="$(resolve_path "$2")"
  OURS_P="$(resolve_path "$3")"
  THEIRS_P="$(resolve_path "$4")"
  printf '%s pwd=%s base=%s ours=%s theirs=%s\n' "$(date)" "$CALLER_PWD" "$BASE_P" "$OURS_P" "$THEIRS_P" >> "$REPO_ROOT/.git/tileset_merge.log"
  exec "$RUBY_BIN" --disable-gems "$REPO_ROOT/tools/tileset_tool.rb" --merge "$BASE_P" "$OURS_P" "$THEIRS_P"
fi

exec "$RUBY_BIN" --disable-gems "$REPO_ROOT/tools/tileset_tool.rb" "$@"
