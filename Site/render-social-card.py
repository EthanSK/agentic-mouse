import os
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ASSETS = Path(__file__).resolve().parents[1] / 'docs' / 'assets'
FONTS = Path(os.environ.get('SOCIAL_CARD_FONT_DIR', '/System/Library/Fonts/Supplemental'))
SIZE = (1200, 630)


def render_social_card():
    base = Image.new('RGB', SIZE, '#0b0d15')
    for center, radius, colour in [((260, 415), (509, 288), '#2c2a63'), ((950, 447), (510, 302), '#48405f')]:
        halo = Image.new('L', SIZE)
        hd = ImageDraw.Draw(halo)
        x, y = center
        rx, ry = radius
        for level in range(1, 102):
            factor = 1 - level / 120
            hd.ellipse((x-rx*factor,y-ry*factor,x+rx*factor,y+ry*factor), fill=level)
        base = Image.composite(Image.new('RGB', SIZE, colour), base, halo.filter(ImageFilter.GaussianBlur(55)))
    base = base.convert('RGBA')
    d = ImageDraw.Draw(base)
    font = lambda name, size: ImageFont.truetype(str(FONTS / name), size)
    title_font = font('Arial Bold.ttf', 106)
    label_font = font('Arial Bold.ttf', 25)
    tagline_font = font('Arial Bold.ttf', 35)
    d.text((600, 124), 'Agentic Mouse', font=title_font, fill='#f3efff', anchor='mm')
    # Use the homepage's own slogan for the share card. — GPT-6.3 Astra
    home = (ASSETS.parent / 'index.html').read_text()
    heading = re.search(r'<h1 id="hero-title">(.+?)</h1>', home, re.S)[1]
    tagline = ' '.join(re.sub(r'<[^>]+>', '', heading).split())
    d.text((600, 205), tagline, font=tagline_font, fill='#d6c9f5', anchor='mm')
    d.rounded_rectangle((536,249,664,251), radius=1, fill='#b8a4ef')
    for x in range(97, 1110, 22):
        for y in range(281, 515, 22):
            d.point((x,y), '#645779')

    razer = Image.open(ASSETS / 'razer-angled.webp').convert('RGB')
    gray = razer.convert('L')
    alpha = gray.point(lambda v: 255 if v < 107 else max(0, round((145-v)*255/38)))
    razer.putalpha(alpha)
    razer = razer.crop(alpha.getbbox())

    corsair = Image.open(ASSETS / 'corsair.webp').convert('RGBA')
    corsair = corsair.crop(corsair.getchannel('A').getbbox())
    for mouse, center, bounds in [(razer, (343, 408), (419, 260)), (corsair, (867, 400), (288, 277))]:
        alpha = mouse.getchannel('A')
        mouse = ImageEnhance.Brightness(mouse.convert('RGB')).enhance(1.30 if center[0] < 500 else 1.20)
        mouse.putalpha(alpha)
        mouse.thumbnail(bounds, Image.Resampling.LANCZOS)
        x, y = (center[0] - mouse.width//2, center[1] - mouse.height//2)
        shadow = Image.new('RGBA', SIZE)
        mask = Image.new('L', SIZE)
        mask.paste(mouse.getchannel('A'), (x, y+13))
        shadow.putalpha(mask.filter(ImageFilter.GaussianBlur(16)).point(lambda v: round(v*.75)))
        base.alpha_composite(shadow)
        base.alpha_composite(mouse, (x,y))
    d = ImageDraw.Draw(base)
    d.text((343, 565), 'RAZER NAGA', font=label_font, fill='#d9ebd6', anchor='mm')
    d.text((867, 565), 'CORSAIR SCIMITAR', font=label_font, fill='#fff0ac', anchor='mm')
    base.convert('RGB').save(ASSETS / 'social-card.png', optimize=True)



if __name__ == '__main__':
    render_social_card()
