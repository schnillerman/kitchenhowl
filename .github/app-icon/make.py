#!/usr/bin/env python3
"""Write the launcher icons of KitchenHowl into the Android resources (used by the APK build).

The logo of the fork in white on a plain background; the resources in the tree stay as upstream.
"""
import re
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / 'kitchenowl/android/app/src/main/res'
LOGO = ROOT / '.github/fork-readme/logo.jpg'
BACKGROUND = '#00626D'
PETROL = tuple(int(BACKGROUND[i:i + 2], 16) for i in (1, 3, 5)) + (255,)

mask = Image.open(LOGO).convert('L').point(lambda v: max(0, min(255, int((v - 40) * 255 / 190))))
mask = mask.crop(mask.getbbox())
# center of the smallest circle around the white pixels, so the motif fills the round safe zone
small = mask.copy(); small.thumbnail((300, 300))
pts = [(x, y) for y in range(small.height) for x in range(small.width) if small.getpixel((x, y)) > 128]
cx, cy = small.width / 2, small.height / 2
for i in range(1, 600):
    fx, fy = max(pts, key=lambda p: (p[0] - cx) ** 2 + (p[1] - cy) ** 2)
    cx += (fx - cx) / (i + 1); cy += (fy - cy) / (i + 1)
radius = max(((x - cx) ** 2 + (y - cy) ** 2) ** .5 for x, y in pts)
k = mask.width / small.width; cx, cy, radius = cx * k, cy * k, radius * k
def motif(size, r):
    scale = r / radius
    m = mask.resize((round(mask.width * scale), round(mask.height * scale)), Image.LANCZOS)
    a = Image.new('L', (size, size), 0); a.paste(m, (round(size / 2 - cx * scale), round(size / 2 - cy * scale)))
    im = Image.new('RGBA', (size, size), (255, 255, 255, 0)); im.putalpha(a)
    return im
for dens, f in (('mdpi', 1), ('hdpi', 1.5), ('xhdpi', 2), ('xxhdpi', 3), ('xxxhdpi', 4)):
    d = '%s/mipmap-%s/' % (RES, dens)
    fg = motif(round(108 * f), 33 * f)
    fg.save(d + 'ic_launcher_foreground.png'); fg.save(d + 'ic_launcher_monochrome.png')
    n = round(48 * f)
    for name, shape in (('ic_launcher.png', 'square'), ('ic_launcher_round.png', 'round')):
        big = n * 4
        bg = Image.new('L', (big, big), 0); dr = ImageDraw.Draw(bg)
        if shape == 'round': dr.ellipse((0, 0, big - 1, big - 1), fill=255)
        else: dr.rounded_rectangle((0, 0, big - 1, big - 1), radius=big // 6, fill=255)
        im = Image.new('RGBA', (big, big), PETROL); im.alpha_composite(motif(big, big * .46)); im.putalpha(bg)
        im.resize((n, n), Image.LANCZOS).save(d + name)

colors = RES / 'values/colors.xml'
text, count = re.subn(r'(name="ic_launcher_background">)#[0-9A-Fa-f]+<', r'\g<1>#FF%s<' % BACKGROUND[1:], colors.read_text())
assert count == 1, 'ic_launcher_background not found'
colors.write_text(text)
