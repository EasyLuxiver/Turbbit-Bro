"""Bake a white brush-swipe texture for the hover state.

A rough horizontal stroke: varying thickness, dry-brush gaps along the bottom
edge, soft ends. 3-slice friendly (uniform middle).
"""
import random
from PIL import Image, ImageDraw, ImageFilter

W, H = 320, 110
OUT = r'd:\GAMESTUDIO\TURBBIT\assets\ui\brush_white.png'

random.seed(7)
im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(im)

cy = H * 0.52
for x in range(W):
    k = x / (W - 1)
    # thickness peaks in the middle, tapers at the ends
    taper = min(1.0, 3.2 * min(k, 1.0 - k) + 0.12)
    thick = (H * 0.46) * taper * (0.88 + 0.12 * random.random())
    jitter = random.uniform(-2.5, 2.5)
    top = cy - thick * 0.5 + jitter
    bot = cy + thick * 0.5 + jitter
    a = 235 if 0.06 < k < 0.94 else 120
    d.line([(x, top), (x, bot)], fill=(255, 255, 255, a))

# dry-brush gaps: erase thin slivers along the stroke
for _ in range(34):
    x = random.randint(8, W - 8)
    y = random.randint(int(cy - H * 0.16), int(cy + H * 0.18))
    w = random.randint(2, 9)
    h = random.randint(1, 3)
    d.rectangle([x, y, x + w, y + h], fill=(0, 0, 0, 0))

im = im.filter(ImageFilter.GaussianBlur(0.6))
# 模糊会把 RGB 拉向透明黑；重建成纯白 + 原 alpha，笔触才是白的。
alpha = im.split()[3]
white = Image.new('RGBA', im.size, (255, 255, 255, 0))
white.putalpha(alpha)
white.save(OUT)
im = white
print('baked', OUT, im.size)
