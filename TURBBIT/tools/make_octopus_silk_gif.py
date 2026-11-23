import os
from PIL import Image, ImageFilter

SRC = r'd:\GAMESTUDIO\TURBBIT\art_source\octopus\章鱼障碍物'
OUT = r'd:\GAMESTUDIO\TURBBIT\screenshots'
NAMES = ['obst_octopus_tentacle.png', 'obst_octopus_tentacle2.png',
         'obst_octopus_tentacle3.png']
BOX = (437, 150, 1081, 1399)
W, H = 258, 500
BG = (216, 222, 226, 255)


def clean(im):
    im = im.convert('RGBA')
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
        xs = [x for x in range(0, W, 2) if px[x, y] > 100]
        cs.append(sum(xs) / len(xs) if xs else None)
    last = next((c for c in cs if c is not None), W / 2)
    for i in range(H):
        if cs[i] is None:
            cs[i] = last
        last = cs[i]
    sm = []
    for i in range(H):
        lo, hi = max(0, i - 12), min(H, i + 13)
        sm.append(sum(cs[lo:hi]) / (hi - lo))
    return sm


def warp(src, cs, cd, t):
    if t < 1e-6:
        return src.copy()
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    for y in range(H):
        dx = int(round((cd[y] - cs[y]) * t))
        row = src.crop((0, y, W, y + 1))
        out.alpha_composite(row, (dx, y))
    return out


frames = []
for name in NAMES:
    im = Image.open(os.path.join(SRC, name)).crop(BOX).resize((W, H), Image.LANCZOS)
    frames.append(clean(im))
cs = [centerline(f) for f in frames]

order = [0, 1, 2, 1]
steps = 10
seq = []
for i in range(len(order) - 1):
    a, b = order[i], order[i + 1]
    for k in range(steps):
        t = k / float(steps)
        t = t * t * (3 - 2 * t)  # smoothstep
        seq.append(warp(frames[a], cs[a], cs[b], t))
a, b = order[-1], order[0]
for k in range(steps):
    t = k / float(steps)
    seq.append(warp(frames[a], cs[a], cs[b], t * t * (3 - 2 * t)))

gif_frames = []
for f in seq:
    bg = Image.new('RGBA', (W, H), BG)
    bg.alpha_composite(f)
    gif_frames.append(bg.convert('RGB'))
path = os.path.join(OUT, 'octopus-silk.gif')
gif_frames[0].save(path, save_all=True, append_images=gif_frames[1:],
                   duration=40, loop=0, optimize=True)
print('octopus-silk', path, len(gif_frames), os.path.getsize(path))
