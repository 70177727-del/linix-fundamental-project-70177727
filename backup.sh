#!/usr/bin/env bash
# Create a timestamped website archive and retain only the three newest backups.
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE="$ROOT/site"
DEST="$HOME/backups"
if [[ ! -d "$SOURCE" ]]; then echo "Error: website folder not found: $SOURCE" >&2; exit 2; fi
if ! command -v tar >/dev/null 2>&1; then echo "Error: tar is required" >&2; exit 3; fi
mkdir -p "$DEST" || { echo "Error: cannot create backup directory" >&2; exit 4; }
ARCHIVE="$DEST/website-$(date '+%Y%m%d-%H%M%S').tar.gz"
tar -czf "$ARCHIVE" -C "$ROOT" site || { rm -f "$ARCHIVE"; echo "Error: backup failed" >&2; exit 5; }
mapfile -t OLD < <(find "$DEST" -maxdepth 1 -type f -name 'website-*.tar.gz' -printf '%f\n' | sort -r | tail -n +4)
for file in "${OLD[@]}"; do rm -f -- "$DEST/$file" || { echo "Error: could not remove old backup $file" >&2; exit 6; }; done
echo "Backup created: $ARCHIVE"
