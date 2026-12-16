#!/usr/bin/env bash
# Builds a release binary and wraps it in build/AudioConverter.app (ad-hoc signed).
set -euo pipefail
cd "$(dirname "$0")/.."

NAME=AudioConverter
APP="build/$NAME.app"

swift build -c release --arch arm64 --product $NAME
BIN="$(swift build -c release --arch arm64 --show-bin-path)/$NAME"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/$NAME"
cp Resources/Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"

echo "Built $APP"
[[ "${1:-}" == "--run" ]] && open "$APP"
exit 0
