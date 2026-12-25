"""Draws the app icon (1024x1024 RGB, no alpha): a silver crescent over a lavender pillow. python -I tools/icon.py"""
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

S = 4096
img = Image.new("RGB", (S, S))
d = ImageDraw.Draw(img)
for y in range(S):  # midnight sky
    t = y / S
    d.line([(0, y), (S, y)], fill=(int(7 + 30 * t), int(6 + 20 * t), int(20 + 60 * t)))
random.seed(7)
for _ in range(34):
    x, y, r = random.randint(200, S - 200), random.randint(200, 2400), random.choice((10, 14, 20))
    d.ellipse([x - r, y - r, x + r, y + r], fill=(222, 225, 238))
moon = Image.new("L", (S, S), 0)
m = ImageDraw.Draw(moon)
m.ellipse([1120, 420, 2920, 2220], fill=255)
m.ellipse([1580, 200, 3340, 1960], fill=0)
glow = moon.filter(ImageFilter.GaussianBlur(110))
img.paste((170, 160, 225), (0, 0), glow.point(lambda v: v * 0.55))
img.paste((226, 229, 240), (0, 0), moon)
pillow = Image.new("L", (S, S), 0)
p = ImageDraw.Draw(pillow)
# a soft pillow: rounded body with pinched corners
pts = []
def bez(a, b, c, n=60):
    return [tuple((1 - t) ** 2 * a[i] + 2 * (1 - t) * t * b[i] + t * t * c[i] for i in (0, 1)) for t in (k / n for k in range(n + 1))]
tl, tr, br, bl = (520, 2520), (3576, 2520), (3660, 3600), (436, 3600)
pts = bez(tl, (2048, 2860), tr) + bez(tr, (3300, 3060), br) + bez(br, (2048, 3330), bl) + bez(bl, (796, 3060), tl)
p.polygon(pts, fill=255)
img.paste((150, 130, 214), (0, 0), pillow)
d = ImageDraw.Draw(img)
d.line(bez((900, 2900), (2048, 3150), (3196, 2900)), fill=(197, 181, 238), width=70, joint="curve")
out = Path(__file__).resolve().parent.parent / "Assets.xcassets/AppIcon.appiconset/icon.png"
img.resize((1024, 1024), Image.LANCZOS).save(out)
