#!/usr/bin/env bash
# Builds Rebounce.app and copies it to /Applications (override with INSTALL_DIR=~/Applications).
set -euo pipefail
cd "$(dirname "$0")/.."

DEST="${INSTALL_DIR:-/Applications}"

if pgrep -x Rebounce >/dev/null; then
    echo "Rebounce is running; quit it first." >&2
    exit 1
fi

./scripts/bundle.sh
mkdir -p "$DEST"
rm -rf "$DEST/Rebounce.app"
ditto build/Rebounce.app "$DEST/Rebounce.app"
echo "Installed $DEST/Rebounce.app"
