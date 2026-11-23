"""Octopus peristaltic bulge (water-ball-in-a-hose) preview GIF.

One clean base frame + a traveling bulge that moves upward and loops:
- local horizontal widen (1 + A*gauss)
- local vertical displacement (derivative of the gauss) -> stretch above, squeeze below
- slight global sway
"""
import os
import math
from PIL import Image, ImageFilter

SRC = r'd:\GAMESTUDIO\TURBBIT\art_source\octopus\章鱼障碍物\obst_octopus_tentacle2.png'
OUT = r'd:\GAMESTUDIO\TURBBIT\screenshots\octopus-bulge.gif'
BOX = (437, 150, 1081, 1399)
W, H = 258, 500
BG = (216, 222, 226, 255)
A = 0.22          # bulge widen
SIGMA = 52.0      # bulge size in px
KDY = 34.0        # vertical push strength
N = 36
DUR = 45


def clean(src):
    im = src.crop(BOX).resize((W, H), Image.LANCZOS).convert('RGBA')
    a = im.split()[3]
    grow = a.filter(ImageFilter.MaxFilter(5))
    dark = Image.new('RGBA', im.size, (32, 20, 16, 0))
    dark.putalpha(grow)
    out = Image.new('RGBA', im.size, (0, 0, 0, 0))
    out.alpha_composite(dark)
    out.alpha_composite(im)
    a = out.split()[3]
    px = a.load()
    for y in range(int(H * 0.88), H):
        f = (H - y) / float(H * 0.12)
        for x in range(W):
            px[x, y] = int(px[x, y] * f)
    out.putalpha(a)
    return out


def centerline(im):
    a = im.split()[3]
    px = a.load()
    cs = []
    for y in range(H):
        xs = [x for x in range(W) if px[x, y] > 100]
        cs.append(sum(xs) / len(xs) if xs else None)
    last = next((c for c in cs if c is not None), W / 2)
    for i in range(H):
        if cs[i] is None:
            cs[i] = last
        last = cs[i]
    sm = []
    for i in range(H):
        lo, hi = max(0, i - 10), min(H, i + 11)
        sm.append(sum(cs[lo:hi]) / (hi - lo))
    return sm


def frame(base, cs, p):
    src = base.load()
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    po = out.load()
    by = H * 1.15 - p * (H * 1.35)
    sway = 3.0 * math.sin(p * math.tau) * 0.5
    for y in range(H):
        d = (y - by) / SIGMA
        g = math.exp(-d * d)
        s = 1.0 + A * g
        # push rows above the bulge upward, squeeze below
        dy = -KDY * d * g
        sy = int(round(y + dy))
        if sy < 0 or sy >= H:
            continue
        c = cs[sy] + sway * (y / H)
        for x in range(W):
            sx = int(round(c + (x - c) / s))
            if 0 <= sx < W:
                r, gg, b, a = src[sx, sy]
                if a > 0:
                    po[x, y] = (r, gg, b, a)
    return out


def main():
    base = clean(Image.open(SRC).convert('RGBA'))
    cs = centerline(base)
    frames = []
    for i in range(N):
        f = frame(base, cs, i / float(N))
        bg = Image.new('RGBA', (W, H), BG)
        bg.alpha_composite(f)
        frames.append(bg.convert('RGB'))
    frames[0].save(OUT, save_all=True, append_images=frames[1:], duration=DUR,
                   loop=0, optimize=True)
    print('gif', OUT, len(frames), os.path.getsize(OUT))


if __name__ == '__main__':
    main()
