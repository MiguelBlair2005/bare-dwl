#!/usr/bin/env bash
# Install this repo's config files into $HOME.
#
#   ./install.sh        symlink each file (keeps working tree as source of truth)
#   ./install.sh copy   copy each file instead
#
# Existing files are moved to ~/.bare-dwl-backup/<timestamp>/ first.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$REPO/home"
MODE="${1:-link}"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.bare-dwl-backup/$STAMP"

case "$MODE" in
  link|copy) ;;
  *) echo "usage: $0 [link|copy]" >&2; exit 2 ;;
esac

install_one() {
  local src="$1"
  local rel="${src#"$SRC"/}"
  local dst="$HOME/$rel"

  mkdir -p "$(dirname "$dst")"

  # Already linked to this repo: nothing to do.
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    return
  fi

  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mkdir -p "$BACKUP/$(dirname "$rel")"
    mv "$dst" "$BACKUP/$rel"
    echo "backup: ~/$rel"
  fi

  if [ -L "$src" ]; then
    ln -s "$(readlink "$src")" "$dst"
    return
  fi

  if [ "$MODE" = copy ]; then
    cp -p "$src" "$dst"
  else
    ln -s "$src" "$dst"
  fi
}

while IFS= read -r -d '' src; do
  install_one "$src"
done < <(find "$SRC" \( -type f -o -type l \) -print0)

# Helper scripts must stay executable.
find "$SRC/.local/bin" "$SRC/bin" "$SRC/Documents" -type f -exec chmod +x {} +

echo "done ($MODE mode)."
if [ -d "$BACKUP" ]; then
  echo "Replaced files are in $BACKUP"
fi
