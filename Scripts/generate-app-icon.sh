#!/bin/bash
# Render the shared website mark into the app's PNG and all native ICNS sizes.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ICON_WORK="$(mktemp -d)"
trap 'rm -rf "$ICON_WORK"' EXIT
ICON_SET="$ICON_WORK/AppIcon.iconset"
mkdir -p "$ICON_SET"
# Ethan wants the website icon for the app too. Keep the previous macOS
# tile margin around the original mark, without redrawing it. — GPT-6.3 Astra
python3 - "$REPO_ROOT/docs/agentic-mouse-mark.svg" "$ICON_WORK" <<'PYTHON'
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

out = Path(sys.argv[2])
svg = 'http://www.w3.org/2000/svg'
ET.register_namespace('', svg)
tree = ET.parse(sys.argv[1])
mark = tree.getroot()
if mark.get('viewBox') != '0 0 64 64':
    raise SystemExit('Check the tile margin for the new website mark dimensions')
mark.set('width', '896')
mark.set('height', '896')
tree.write(out / 'mark.svg', encoding='unicode')

# The menu bar keeps the small “12-dot mark” in physical mouse orientation.
# Rotate the website grid and space the dots for a 22 × 18 pt template. — GPT-6.3 Astra
keys = mark.findall('svg:g/svg:rect', {'svg': svg})
rows = sorted({float(k.get('y')) for k in keys})
columns = sorted({float(k.get('x')) for k in keys})
cells = {(rows.index(float(k.get('y'))), columns.index(float(k.get('x')))) for k in keys}
if (len(rows), len(columns), len(cells), len(keys)) != (4, 3, 12, 12):
    raise SystemExit('Expected the twelve buttons in the website mark')
status = ET.Element(f'{{{svg}}}svg', width='44', height='36', viewBox='0 0 632 520')
for x, y in sorted(cells):
    ET.SubElement(status, f'{{{svg}}}rect', x=str(x*168), y=str(y*196),
                  width='128', height='128', rx='32', fill='#000000')
ET.ElementTree(status).write(out / 'status.svg', encoding='unicode')
PYTHON
magick -background none -density 288 "$ICON_WORK/mark.svg" \
  -resize 896x896 -gravity center -extent 1024x1024 -strip "$ICON_WORK/master.png"
for SIZE in 16 32 128 256 512; do
  # Exclude export timestamps so rebuilding unchanged artwork leaves no diff.
  magick "$ICON_WORK/master.png" -resize "${SIZE}x${SIZE}" -strip "$ICON_SET/icon_${SIZE}x${SIZE}.png"
  DOUBLE=$((SIZE * 2))
  magick "$ICON_WORK/master.png" -resize "${DOUBLE}x${DOUBLE}" -strip "$ICON_SET/icon_${SIZE}x${SIZE}@2x.png"
done
iconutil -c icns "$ICON_SET" -o "$REPO_ROOT/Resources/AppIcon.icns"
cp "$ICON_WORK/master.png" "$REPO_ROOT/Resources/AppIcon.png"
magick -background none "$ICON_WORK/status.svg" -resize 44x36 -strip \
  "$REPO_ROOT/Resources/StatusIconTemplate.png"
