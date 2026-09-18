#!/usr/bin/env bash
# install.sh — install ha-local as ~/.local/bin/ha-local.
#
#   ./install.sh [--force]
#
# The symlink is the supported install (see README "Install"): it is what lets
# skills resolve `ha-local` from anywhere with `command -v`, and the repo stays
# the single source of truth — a `git pull` here is an update, no reinstall.
# Idempotent: re-running against an up-to-date link is a no-op.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE="$SCRIPT_DIR/ha-local"
TARGET_DIR="$HOME/.local/bin"
TARGET="$TARGET_DIR/ha-local"

usage() {
  cat >&2 <<'EOF'
install.sh — symlink ha-local into ~/.local/bin.

  install.sh [--force]

  --force   replace a ~/.local/bin/ha-local that exists but is not this
            repo's link
EOF
}

force=0
for arg in "$@"; do
  case "$arg" in
    --force) force=1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage; exit 2 ;;
  esac
done

# --- logging -----------------------------------------------------------------
if [ -t 2 ]; then
  _b=$'\033[1m'; _r=$'\033[31m'; _g=$'\033[32m'; _y=$'\033[33m'; _n=$'\033[0m'
else
  _b=''; _r=''; _g=''; _y=''; _n=''
fi
info() { printf '%s==>%s %s\n' "$_b" "$_n" "$*" >&2; }
ok()   { printf '%s  ok%s %s\n' "$_g" "$_n" "$*" >&2; }
warn() { printf '%swarn%s %s\n' "$_y" "$_n" "$*" >&2; }
die()  { printf '%sFAIL%s %s\n' "$_r" "$_n" "$1" >&2; exit "${2:-1}"; }

# --- pre-flight --------------------------------------------------------------

[ -f "$SOURCE" ] || die "no ha-local next to this script (looked in $SCRIPT_DIR)"
[ -x "$SOURCE" ] || chmod +x "$SOURCE"

if [ -d "$TARGET" ]; then
  die "$TARGET is a directory; refusing to touch it"
fi

# --- install -----------------------------------------------------------------

mkdir -p "$TARGET_DIR"

if [ -L "$TARGET" ] && [ "$(readlink -f "$TARGET")" = "$(readlink -f "$SOURCE")" ]; then
  ok "already installed: $TARGET"
elif [ -e "$TARGET" ] || [ -L "$TARGET" ]; then
  if [ "$force" -ne 1 ]; then
    die "$TARGET exists but is not this repo's link; re-run with --force to replace it"
  fi
  warn "replacing $TARGET"
  ln -sfn "$SOURCE" "$TARGET"
  ok "installed: $TARGET -> $SOURCE"
else
  ln -s "$SOURCE" "$TARGET"
  ok "installed: $TARGET -> $SOURCE"
fi

# --- PATH --------------------------------------------------------------------

case ":$PATH:" in
  *":$TARGET_DIR:"*) ;;
  *)
    warn "$TARGET_DIR is not on PATH"
    # shellcheck disable=SC2016  # $PATH is literal advice text, not this script's expansion
    printf '      export PATH="%s:$PATH"\n' "$TARGET_DIR" >&2
    info "add that line to your shell rc, or log in again (~/.profile picks the directory up once it exists)"
    ;;
esac
