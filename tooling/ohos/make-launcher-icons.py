#!/usr/bin/env python3
"""Render Mengjing Android and HarmonyOS launchers from Android vector resources.

  python3 tooling/ohos/make-launcher-icons.py

Layered icons take 1024 px layers (module-configuration-file.md, shortcuts): a
full-bleed background, and a transparent foreground the launcher masks. Writes
into app/ohos and app/android. Needs Inkscape and ImageMagick.
"""
import json
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ANDROID_RES = ROOT / 'app/android/app/src/main/res'
ENTRY_RES = ROOT / 'app/ohos/entry/src/main/resources'
APP_MEDIA = ROOT / 'app/ohos/AppScope/resources/base/media'
NS = '{http://schemas.android.com/apk/res/android}'
SIZE = 1024
# The shortcut guide's foreground: shown at 450 px on the 1024 px layer.
SHORTCUT_GLYPH = 450
DENSITIES = dict(mdpi=1, hdpi=1.5, xhdpi=2, xxhdpi=3, xxxhdpi=4)
# Moon gradient stops and the guiding star. See DreamGlyph in lib/ui/shell.
LIGHT = ('FFFEFA', 'E1DBFF', 'FFD88A')
PALETTE = {'': LIGHT, 'night': LIGHT, 'frost': ('7B6FB5', '352667', 'B67127'), 'ink': ('F5F7FB',) * 3}


def render(svg, out, size=SIZE):
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        png = Path(tmp) / 'layer.png'
        subprocess.run(['inkscape', '--pipe', '--export-png-use-dithering=false',
                        f'--export-width={size}', f'--export-height={size}',
                        f'--export-filename={png}'], input=svg.encode(), check=True)
        subprocess.run(['magick', str(png), '-strip', '-depth', '8', '-define', 'png:compression-level=9', str(out)], check=True)


def layered(path, background, foreground):
    path.write_text(json.dumps({'layered-image': {
        'background': f'$media:{background}', 'foreground': f'$media:{foreground}',
    }}, indent=2) + '\n')


def android_colour(res_dir, name):
    """`#FFRRGGBB` of a <color> in res_dir/entry_colors.xml, as `#RRGGBB`."""
    root = ET.parse(ANDROID_RES / res_dir / 'entry_colors.xml').getroot()
    return '#' + next(c.text for c in root.findall('color') if c.get('name') == name)[3:]


def shortcuts():
    """新对话 and 语音输入: Android's glyphs and colours (values, values-night)."""
    scale = SHORTCUT_GLYPH / 24
    inset = (SIZE - SHORTCUT_GLYPH) / 2
    for theme, res_dir in (('base', 'values'), ('dark', 'values-night')):
        media = ENTRY_RES / theme / 'media'
        fill = android_colour(res_dir, 'shortcut_icon_background')
        render(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {SIZE} {SIZE}"><rect width="{SIZE}" height="{SIZE}" fill="{fill}"/></svg>',
               media / 'shortcut_background.png')
        glyph = android_colour(res_dir, 'shortcut_icon_glyph')
        for name in ('new_chat', 'voice'):
            vector = ET.parse(ANDROID_RES / f'drawable/ic_shortcut_{name}_glyph.xml').getroot()
            data = vector.find('group/path').get(f'{NS}pathData')
            render(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {SIZE} {SIZE}">'
                   f'<g transform="translate({inset} {inset}) scale({scale})"><path fill="{glyph}" d="{data}"/></g></svg>',
                   media / f'shortcut_{name}_foreground.png')
    for name in ('new_chat', 'voice'):
        layered(ENTRY_RES / f'base/media/shortcut_{name}.json', 'shortcut_background', f'shortcut_{name}_foreground')


def launcher_icons():
    source = ET.parse(ANDROID_RES / 'drawable/ic_launcher_monochrome.xml')
    moon, star = [p.get(f'{NS}pathData') for p in source.findall('group/path')]
    for name, (light, dark, gold) in PALETTE.items():
        base = 'ic_launcher' + (f'_{name}' if name else '')
        prefix = f'{name}_' if name else ''
        xml = ET.parse(ANDROID_RES / f'drawable/{base}_background.xml')
        gradient = xml.find('.//gradient')
        start, end = [item.get(f'{NS}color')[3:] for item in gradient.findall('item')]
        x1, y1, x2, y2 = [gradient.get(f'{NS}{key}') for key in ('startX', 'startY', 'endX', 'endY')]

        def svg(view, body):
            return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}"><defs>'
                    f'<linearGradient id="b" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">'
                    f'<stop offset="0" stop-color="#{start}"/><stop offset="1" stop-color="#{end}"/></linearGradient>'
                    '<linearGradient id="m" gradientUnits="userSpaceOnUse" x1="34" y1="34" x2="75" y2="79">'
                    f'<stop offset="0" stop-color="#{light}"/><stop offset="1" stop-color="#{dark}"/></linearGradient>'
                    f'</defs>{body}</svg>')

        mark = f'<path fill="url(#m)" d="{moon}"/><path fill="#{gold}" d="{star}"/>'
        background = APP_MEDIA / f'{prefix}background.png'
        foreground = APP_MEDIA / f'{prefix}foreground.png'
        render(svg('0 0 108 108', '<rect width="108" height="108" fill="url(#b)"/>'), background)
        render(svg('0 0 108 108', mark), foreground)
        layered(APP_MEDIA / (f'icon_{name}.json' if name else 'layered_image.json'), background.stem, foreground.stem)
        if not name:
            media = ENTRY_RES / 'base/media'
            for layer in [background, foreground]:
                shutil.copyfile(layer, media / layer.name)
            tile = svg('18 18 72 72', '<rect x="18" y="18" width="72" height="72" rx="16" fill="url(#b)"/>' + mark)
            render(tile, media / 'icon.png', 192)
            render(tile, media / 'start_icon.png', 648)
        with tempfile.TemporaryDirectory() as tmp:
            for suffix, radius in [('', 16), ('_round', 36), ('_foreground', None)]:
                source_png = foreground
                if radius:
                    source_png = Path(tmp) / 'tile.png'
                    rect = f'<rect x="18" y="18" width="72" height="72" rx="{radius}" fill="url(#b)"/>'
                    render(svg('18 18 72 72', rect + mark), source_png)
                for bucket, factor in DENSITIES.items():
                    width = int((48 if radius else 108) * factor)
                    out = ANDROID_RES / f'mipmap-{bucket}/{base}{suffix}.png'
                    subprocess.run(['magick', str(source_png), '-resize', f'{width}x{width}', '-strip', '-depth', '8',
                                    f'PNG32:{out}'], check=True)


if __name__ == '__main__':
    shortcuts()
    launcher_icons()
