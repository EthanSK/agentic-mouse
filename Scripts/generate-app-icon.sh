#!/bin/bash
# Render Resources/AppIcon.svg into the app's PNG and all native ICNS sizes.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ICON_WORK="$(mktemp -d)"
trap 'rm -rf "$ICON_WORK"' EXIT
ICON_SET="$ICON_WORK/AppIcon.iconset"
mkdir -p "$ICON_SET"
# The native grid icon has its own editable source and includes the macOS tile margin.
# The older website mark contains a mouse outline and cannot reproduce this icon.
magick -background none -density 144 "$REPO_ROOT/Resources/AppIcon.svg" \
  -resize 1024x1024 -strip "$ICON_WORK/master.png"
for SIZE in 16 32 128 256 512; do
  # Exclude export timestamps so rebuilding unchanged artwork leaves no diff.
  magick "$ICON_WORK/master.png" -resize "${SIZE}x${SIZE}" -strip "$ICON_SET/icon_${SIZE}x${SIZE}.png"
  DOUBLE=$((SIZE * 2))
  magick "$ICON_WORK/master.png" -resize "${DOUBLE}x${DOUBLE}" -strip "$ICON_SET/icon_${SIZE}x${SIZE}@2x.png"
done
iconutil -c icns "$ICON_SET" -o "$REPO_ROOT/Resources/AppIcon.icns"
cp "$ICON_WORK/master.png" "$REPO_ROOT/Resources/AppIcon.png"
# Derive the menu-bar mark from the same twelve rectangles, without the opaque
# macOS app tile. A template must have transparent gaps to follow system appearance.
# Ethan's "12-dot mark" keeps one editable artwork source. — GPT-6.1 Sol
python3 - "$REPO_ROOT/Resources/AppIcon.svg" "$ICON_WORK/status.svg" <<'PY'
import sys
import xml.etree.ElementTree as ET
source = ET.parse(sys.argv[1]).getroot()
namespace = '{http://www.w3.org/2000/svg}'
grid = source.find(f'{namespace}g')
if grid is None or len(grid.findall(f'.//{namespace}rect')) != 12:
    raise SystemExit('AppIcon.svg must contain the canonical twelve-button grid')
rectangles = grid.findall(f'.//{namespace}rect')
left = min(float(rect.attrib['x']) for rect in rectangles)
top = min(float(rect.attrib['y']) for rect in rectangles)
right = max(float(rect.attrib['x']) + float(rect.attrib['width']) for rect in rectangles)
bottom = max(float(rect.attrib['y']) + float(rect.attrib['height']) for rect in rectangles)
result = ET.Element(f'{namespace}svg', {'width': '44', 'height': '36', 'viewBox': f'{left:g} {top:g} {right-left:g} {bottom-top:g}'})
for element in grid.iter():
    if 'fill' in element.attrib:
        element.set('fill', '#000000')
result.append(grid)
ET.ElementTree(result).write(sys.argv[2], encoding='unicode')
PY
magick -background none "$ICON_WORK/status.svg" -resize 44x36 -strip \
  "$REPO_ROOT/Resources/StatusIconTemplate.png"
