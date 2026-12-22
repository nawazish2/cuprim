#!/usr/bin/env bash
# Rebuild Cuprim app icon via Apple Icon Composer (ictool) → Finder/Dock/About.
# Edit the two vector layers directly in AppIcon.icon.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ICON="$ROOT/Sources/Cuprim/Resources/AppIcon/AppIcon.icon"
EXPORTS="$ROOT/Design/AppIcon/Exports"
RES="$ROOT/Sources/Cuprim/Resources/AppIcon"

ICTOOL=""
for c in \
  "/Applications/Xcode-beta.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool" \
  "/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool"
do
  if [ -x "$c" ]; then ICTOOL="$c"; break; fi
done
if [ -z "$ICTOOL" ]; then
  echo "error: ictool not found (need Xcode 26+ Icon Composer)" >&2
  exit 1
fi

mkdir -p "$EXPORTS"

echo "→ Exporting Liquid Glass renders with Icon Composer…"
"$ICTOOL" "$ICON" --export-image --output-file "$EXPORTS/Cuprim-Default-1024.png" \
  --platform macOS --rendition Default --width 1024 --height 1024 --scale 1 --design-generation 26
"$ICTOOL" "$ICON" --export-image --output-file "$EXPORTS/Cuprim-Dark-1024.png" \
  --platform macOS --rendition Dark --width 1024 --height 1024 --scale 1 --design-generation 26

cp "$EXPORTS/Cuprim-Default-1024.png" "$RES/AppIcon-1024.png"
cp "$EXPORTS/Cuprim-Default-1024.png" "$RES/AppIcon-About.png"

compiled="$(mktemp -d)"
trap 'rm -rf "$compiled"' EXIT
xcrun actool --compile "$compiled" --platform macosx --minimum-deployment-target 26.0 \
  --app-icon AppIcon --output-partial-info-plist "$compiled/partial.plist" "$ICON"
cp "$compiled/AppIcon.icns" "$RES/AppIcon.icns"
echo "✓ Exported Icon Composer artwork and Finder icon"
