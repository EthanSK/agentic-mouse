#!/bin/bash
# Render the shared website mark into the app's PNG and all native ICNS sizes.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ICON_WORK="$(mktemp -d)"
trap 'rm -rf "$ICON_WORK"' EXIT
ICON_SET="$ICON_WORK/AppIcon.iconset"
mkdir -p "$ICON_SET"
# Eclipse shares one SVG with the website. Leave its outer mask to macOS so
# Finder does not shrink the dark tile onto a pale backing. — GPT-6.3 Astra
python3 - "$REPO_ROOT/docs/agentic-mouse-mark.svg" "$ICON_WORK" <<'PYTHON'
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

out = Path(sys.argv[2])
svg = 'http://www.w3.org/2000/svg'
ET.register_namespace('', svg)
tree = ET.parse(sys.argv[1])
mark = tree.getroot()
artwork = mark.find("svg:g[@id='artwork']", {'svg': svg})
if artwork is None or artwork.get('clip-path') != 'url(#tile)':
    raise SystemExit('Expected the shared artwork with a web-only corner mask')
del artwork.attrib['clip-path']
tree.write(out / 'mark.svg', encoding='unicode')

# Ethan wants the menu bar to read as the Eclipse mouse, even at 18 pt.
# Use its actual shell and upright keypad. Translate the bright upper-right
# rim into opacity so macOS can tint the whole mark, including in active modes.
# Size the wheel and keys for the small template, without the tile or blur. — GPT-6.3 Astra
body = mark.find(".//svg:path[@id='ec-body']", {'svg': svg})
wheel = mark.find(".//svg:rect[@id='ec-wheel']", {'svg': svg})
if body is None or wheel is None:
    raise SystemExit('Expected the Eclipse mouse body and wheel')
keys = mark.findall('.//svg:g[@data-thumb-grid]/svg:rect', {'svg': svg})
rows = sorted({float(k.get('y')) for k in keys})
columns = sorted({float(k.get('x')) for k in keys})
cells = {(rows.index(float(k.get('y'))), columns.index(float(k.get('x')))) for k in keys}
if (len(rows), len(columns), len(cells), len(keys)) != (4, 3, 12, 12):
    raise SystemExit('Expected the twelve buttons in the website mark')
status = ET.Element(f'{{{svg}}}svg', width='44', height='36', viewBox='0 0 44 36')
rim = ET.SubElement(status, f'{{{svg}}}linearGradient', id='rim',
                    x1='20%', y1='80%', x2='75%', y2='20%')
ET.SubElement(rim, f'{{{svg}}}stop', {'offset': '0', 'stop-opacity': '.62'})
ET.SubElement(rim, f'{{{svg}}}stop', offset='1')
axis = float(wheel.get('x')) + float(wheel.get('width')) / 2
ET.SubElement(status, f'{{{svg}}}path', {
    'd': body.attrib['d'], 'fill': 'none', 'stroke': 'url(#rim)', 'stroke-width': '64',
    'transform': f'translate(22 18) scale(.044 .042) translate({-axis} -512)',
})
ET.SubElement(status, f'{{{svg}}}rect', x='20.5', y='5', width='3', height='6', rx='1.5')
for row, column in sorted(cells):
    ET.SubElement(status, f'{{{svg}}}rect', x=str(15.5 + column*5), y=str(13 + row*4.5),
                  width='3', height='3', rx='1')
ET.ElementTree(status).write(out / 'status.svg', encoding='unicode')
PYTHON
# ImageMagick's built-in SVG reader drops the blurred glow and clipping.
# Use a pinned renderer only during artwork regeneration. — GPT-6.3 Astra
npm install --prefix "$ICON_WORK" --ignore-scripts --no-fund --no-audit \
  --no-package-lock --no-save @resvg/resvg-js@2.6.2
(
  cd "$ICON_WORK"
  node <<'JS'
const fs = require('node:fs');
const { Resvg } = require('@resvg/resvg-js');
const image = new Resvg(fs.readFileSync('mark.svg')).render();
if (image.width !== 1024 || image.height !== 1024 ||
    image.pixels.some((value, i) => i % 4 === 3 && value !== 255)) {
  throw new Error('The Mac icon must fill an opaque 1024 × 1024 square');
}
fs.writeFileSync('master.png', image.asPng());
fs.writeFileSync('status.png', new Resvg(fs.readFileSync('status.svg')).render().asPng());
JS
)
for SIZE in 16 32 128 256 512; do
  # Exclude export timestamps so rebuilding unchanged artwork leaves no diff.
  magick "$ICON_WORK/master.png" -resize "${SIZE}x${SIZE}" -strip "$ICON_SET/icon_${SIZE}x${SIZE}.png"
  DOUBLE=$((SIZE * 2))
  magick "$ICON_WORK/master.png" -resize "${DOUBLE}x${DOUBLE}" -strip "$ICON_SET/icon_${SIZE}x${SIZE}@2x.png"
done
iconutil -c icns "$ICON_SET" -o "$REPO_ROOT/Resources/AppIcon.icns"
cp "$ICON_WORK/master.png" "$REPO_ROOT/Resources/AppIcon.png"
cp "$ICON_WORK/status.png" "$REPO_ROOT/Resources/StatusIconTemplate.png"
