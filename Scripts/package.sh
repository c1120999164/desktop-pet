#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

swift build -c release

APP_NAME="桌面小宠物.app"
APP="$ROOT/$APP_NAME"
DESKTOP_APP="$HOME/Desktop/$APP_NAME"
BIN="$ROOT/.build/release/DesktopPet"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$ROOT/Info.plist" "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"
cp "$BIN" "$APP/Contents/MacOS/DesktopPet"
chmod +x "$APP/Contents/MacOS/DesktopPet"

# Ad-hoc sign so this Mac can open the bundle by double-click.
codesign --force --deep --sign - "$APP"

rm -rf "$DESKTOP_APP"
cp -R "$APP" "$DESKTOP_APP"
codesign --force --deep --sign - "$DESKTOP_APP"

echo "Packed: $DESKTOP_APP"
