#!/usr/bin/env bash
# Open Apple Icon Composer with Cuprim square layers (macOS 26 standard workflow).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ICON="$ROOT/Sources/Cuprim/Resources/AppIcon/AppIcon.icon"

ICON_COMPOSER=""
for c in \
  "/Applications/Xcode-beta.app/Contents/Applications/Icon Composer.app" \
  "/Applications/Xcode.app/Contents/Applications/Icon Composer.app" \
  "/Applications/Icon Composer.app"
do
  if [ -d "$c" ]; then ICON_COMPOSER="$c"; break; fi
done

if [ -z "$ICON_COMPOSER" ]; then
  echo "Icon Composer not found."
  echo "Install Xcode 26+ or download from: https://developer.apple.com/icon-composer/"
  exit 1
fi

open -a "$ICON_COMPOSER" "$ICON"
