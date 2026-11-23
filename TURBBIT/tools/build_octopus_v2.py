"""Octopus v2: clean outline, mesh-style interpolated frames, ping-pong strip + GIF.

- Crop the three source frames to a fixed box, correct aspect (129x250 at 1x, 2x bake).
- Add a uniform 1.5 px dark outer contour (kills the dirty downscale edge).
- Build in-between frames by per-row horizontal warping between source centerlines.
- Fade the bottom 12% so the cut end dissolves into the deep water.
- Build a 16-frame ping-pong strip and a GIF preview.
"""
import os
from PIL import Image, ImageFilter

SRC = r'd:\GAMESTUDIO\TURBBIT\art_source\octopus\章鱼障碍物'
OUT = r'd:\GAMESTUDIO\TURBBIT\assets\art'
GIF = r'd:\GAMESTUDIO\TURBBIT\screenshots\octopus-preview-v2.gif'
NAMES = ['obst_octopus_tentacle.png', 'obst_octopus_tentacle2.png',
         'obst_octopus_tentacle3.png']
BOX = (437, 150, 1081, 1399)
W, H = 129 * 2, 250 * 2


def clean(im: Image.Image) -> Image.Image:
    im = im.convert('RGBA')
    alpha = im.split()[3]
    # 1) 统一外轮廓：膨胀后的暗色剪影垫在下面。
    grow = alpha.filter(ImageFilter.MaxFilter(5))
    dark = Image.new('RGBA', im.size, (32, 20, 16, 0))
    dark.putalpha(grow)
    out = Image.new('RGBA', im.size, (0, 0, 0, 0))
    out.alpha_composite(dark)
    out.alpha_composite(im)
    # 2) 底部 12% 渐隐到透明，避免在水下切一条平口。
    a = out.split()[3]
    px = a.load()
    for y in range(int(H * 0.88), H):
        f = (H - y) / float(H * 0.12)
        for x in range(W):
            px[x, y] = int(px[x, y] * f)
    out.putalpha(a)
    return out


def centerline(im: Image.Image):
    a = im.split()[3]
    px = a.load()
    cs = []
    for y in range(H):
        xs = [x for x in range(0, W, 2) if px[x, y] > 100]
        cs.append(sum(xs) / len(xs) if xs else None)
    # fill gaps and smooth
    last = next((c for c in cs if c is not None), W / 2)
    for i in range(H):
        if cs[i] is None:
            cs[i] = last
        last = cs[i]
    sm = []
    for i in range(H):
        lo = max(0, i - 12)
        hi = min(H, i + 13)
        sm.append(sum(cs[lo:hi]) / (hi - lo))
    return sm


def warp(src: Image.Image, c_src, c_dst, t: float) -> Image.Image:
    if abs(t) < 1e-6:
        return src.copy()
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    for y in range(H):
        dx = int(round((c_dst[y] - c_src[y]) * t))
        if dx == 0:
            out.alpha_composite(src.crop((0, y, W, y + 1)), (0, y))
        else:
            row = src.crop((0, y, W, y + 1))
            out.alpha_composite(row, (dx, y))
    return out


def main():
    frames = []
    for name in NAMES:
        im = Image.open(os.path.join(SRC, name)).crop(BOX).resize((W, H), Image.LANCZOS)
        frames.append(clean(im))
    cs = [centerline(f) for f in frames]

    seq = []
    order = [0, 1, 2, 1]  # ping-pong path
    steps = 6
    for i in range(len(order) - 1):
        a, b = order[i], order[i + 1]
        for k in range(steps):
            t = k / float(steps)
            seq.append(warp(frames[a], cs[a], cs[b], t))
    # close the loop
    a, b = order[-1], order[0]
    for k in range(steps):
        seq.append(warp(frames[a], cs[a], cs[b], k / float(steps)))

    strip = Image.new('RGBA', (W * len(seq), H), (0, 0, 0, 0))
    for i, f in enumerate(seq):
        strip.alpha_composite(f, (i * W, 0))
    strip.save(os.path.join(OUT, 'octopus_strip.png'))
    print('strip', strip.size, len(seq), 'frames')

    small = [f.resize((W // 2, H // 2), Image.LANCZOS) for f in seq]
    small[0].save(GIF, save_all=True, append_images=small[1:], duration=90,
                  loop=0, optimize=True)
    print('gif', GIF, len(small), os.path.getsize(GIF))


if __name__ == '__main__':
    main()
