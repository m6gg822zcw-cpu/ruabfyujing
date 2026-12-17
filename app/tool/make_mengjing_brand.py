#!/usr/bin/env python3
"""Render Mengjing's iOS launcher variants, startup tiles, and animated chat indicators.
Requires CairoSVG and Pillow. Paths correspond to lib/ui/shell/dream_glyph.dart.
"""
from pathlib import Path
from io import BytesIO
import math, json
import cairosvg
from PIL import Image

APP = Path(__file__).resolve().parents[1]
BRAND = APP / 'assets/brand'
ASSETS = APP / 'ios/Runner/Assets.xcassets'
MOON = 'M58 28 C40 26 27 39 27 54 C27 69 39 81 54 81 C68 81 78 72 81 60 C70 69 54 66 48 55 C42 44 48 33 58 28 Z'
STAR = 'M68 28 C69.8 39 71 41 81 43 C71 45 69.8 47 68 58 C66.2 47 65 45 55 43 C65 41 66.2 39 68 28 Z'
PALETTES = {
    'Mist': ('30255F','8D77E5','FFFEFA','E1DBFF','FFD88A'),
    'Night': ('161327','453973','FFFEFA','E1DBFF','FFD88A'),
    'Frost': ('FFFDFB','E5E0FF','7B6FB5','352667','B67127'),
    'Ink': ('20202D','434354','F5F7FB','F5F7FB','F5F7FB'),
}

def render(svg, size):
    data = cairosvg.svg2png(bytestring=svg.encode(), output_width=size[0]*2, output_height=size[1]*2)
    return Image.open(BytesIO(data)).resize(size, Image.Resampling.LANCZOS)

def tile(key):
    a,b,c,d,e = PALETTES[key]
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="18 18 72 72" width="1024" height="1024">
<defs>
<linearGradient id="base" gradientUnits="userSpaceOnUse" x1="18" y1="18" x2="83" y2="93"><stop stop-color="#{a}"/><stop offset="1" stop-color="#{b}"/></linearGradient>
<linearGradient id="light" gradientUnits="userSpaceOnUse" x1="34" y1="34" x2="75" y2="79"><stop stop-color="#{c}"/><stop offset="1" stop-color="#{d}"/></linearGradient>
</defs>
<path fill="url(#base)" d="M18 18H90V90H18Z"/>
<path fill="url(#light)" d="{MOON}"/>
<path fill="#{e}" d="{STAR}"/>
</svg>
'''

def icons():
    BRAND.mkdir(parents=True,exist_ok=True)
    for key in PALETTES:
        svg = tile(key)
        bitmap = render(svg,(1024,1024)).convert('RGB')
        tag = 'AppIcon' + (key if key != 'Mist' else '')
        if key == 'Mist':
            (BRAND/'mengjing.svg').write_text(svg)
            bitmap.save(BRAND/'mengjing.png',optimize=True)
        bitmap.save(ASSETS/f'{tag}.appiconset/{tag}-1024.png',optimize=True)
        bitmap.resize((512,512),Image.Resampling.LANCZOS).save(ASSETS/f'LaunchIcon{key}.imageset/LaunchIcon{key}.png',optimize=True)

def indicator():
    out = APP / 'assets/whale'
    out.mkdir(parents=True,exist_ok=True)
    levels = []
    for level,(n,ms) in enumerate([(1,0),(24,30),(24,20),(36,20)],1):
        sheet = Image.new('RGBA',(120*min(n,6),96*math.ceil(n/6)))
        for frame in range(n):
            t = 2*math.pi*frame/n
            f = 1 if n==1 else .87+.17*math.cos(t)
            svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="9 18 90 72" fill="white">
            <path d="{MOON}" transform="rotate({8*math.sin(t)} 54 54)"/>
            <path d="{STAR}" transform="translate(68 {43-1.75*math.sin(t)}) rotate({8*math.sin(t)}) scale({f}) translate(-68 -43)"/></svg>'''
            sheet.paste(render(svg,(120,96)), (120*(frame%6),96*(frame//6)))
        filename = f'whale_{level}.png'
        sheet.save(out/filename, optimize=True)
        levels.append(dict(level=level,image=filename,frames=n,frameMs=ms,source='mengjing.svg'))
    (out/'whale.json').write_text(json.dumps(dict(frameWidth=120,frameHeight=96,columns=6,levels=levels),indent=2)+'\n')

if __name__=='__main__':
    icons()
    indicator()
