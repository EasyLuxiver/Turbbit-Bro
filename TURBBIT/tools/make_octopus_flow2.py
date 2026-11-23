"""Octopus: smoother optical-flow loop with a rebuilt clean contour.

- Flow on blurred grayscale, Gaussian-smoothed flow (no jitter).
- Warp the INTERIOR art only, then rebuild the 1.5 px contour from the warped
  alpha -> the edge no longer gets squeezed/thinned by the warp.
- smoothstep easing per segment + 16 steps, 28 ms.
"""
import os
import numpy as np
import cv2
from PIL import Image, ImageFilter

SRC = r'd:\GAMESTUDIO\TURBBIT\art_source\octopus\章鱼障碍物'
OUT = r'd:\GAMESTUDIO\TURBBIT\screenshots\octopus-flow2.gif'
NAMES = ['obst_octopus_tentacle.png', 'obst_octopus_tentacle2.png',
         'obst_octopus_tentacle3.png']
BOX = (437, 150, 1081, 1399)
W, H = 258, 500
BG = (216, 222, 226, 255)
STEPS = 16
DUR = 28


def load(path):
    im = Image.open(path).crop(BOX).resize((W, H), Image.LANCZOS).convert('RGBA')
    arr = np.array(im, dtype=np.float32) / 255.0
    a = arr[..., 3:4]
    rgb = arr[..., :3] * a
    g = (rgb.mean(axis=2) * 255.0 + (1.0 - a[..., 0]) * 180.0)
    g = cv2.GaussianBlur(g.astype(np.uint8), (5, 5), 0)
    return rgb, a, g


def smooth_flow(f):
    return cv2.GaussianBlur(f, (21, 21), 0)


def warp(arr, flow, t):
    h, w = flow.shape[:2]
    gx, gy = np.meshgrid(np.arange(w), np.arange(h))
    mx = (gx - flow[..., 0] * t).astype(np.float32)
    my = (gy - flow[..., 1] * t).astype(np.float32)
    out = cv2.remap(arr, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
    return out


def compose(rgb, a):
    # rebuild the contour from the warped alpha
    alpha_img = Image.fromarray((np.clip(a[..., 0], 0, 1) * 255).astype(np.uint8))
    grow = alpha_img.filter(ImageFilter.MaxFilter(5))
    ga = np.array(grow, dtype=np.float32) / 255.0
    out = np.zeros((H, W, 4), dtype=np.float32)
    # dark contour underneath
    out[..., 0] = 32 / 255.0
    out[..., 1] = 20 / 255.0
    out[..., 2] = 16 / 255.0
    out[..., 3] = ga
    # art over it
    art_rgb = np.clip(rgb / np.maximum(a, 1e-4), 0, 1)
    out[..., :3] = art_rgb * a + out[..., :3] * (1.0 - a)
    out[..., 3] = np.clip(a[..., 0] + ga * (1.0 - a[..., 0]), 0, 1)
    # bottom fade
    yy = np.arange(H)[:, None] / float(H)
    fade = np.clip((1.0 - yy) / 0.12, 0.0, 1.0)
    out[..., 3] *= fade
    return Image.fromarray((out * 255).astype(np.uint8), 'RGBA')


def main():
    frames = [load(os.path.join(SRC, n)) for n in NAMES]
    order = [0, 1, 2, 1]
    flows = {}
    for a, b in [(0, 1), (1, 2), (2, 1), (1, 0)]:
        if (a, b) in flows:
            continue
        f = cv2.calcOpticalFlowFarneback(frames[a][2], frames[b][2], None,
                                         0.5, 4, 21, 3, 5, 1.2, 0)
        flows[(a, b)] = smooth_flow(f)
    gif = []
    for i in range(len(order) - 1):
        a, b = order[i], order[i + 1]
        for k in range(STEPS):
            t = k / float(STEPS)
            t = t * t * (3 - 2 * t)
            if t <= 0.5:
                rgb = warp(frames[a][0], flows[(a, b)], t)
                al = warp(frames[a][1], flows[(a, b)], t)
            else:
                rgb = warp(frames[b][0], flows[(b, a)], 1.0 - t)
                al = warp(frames[b][1], flows[(b, a)], 1.0 - t)
            al = al[..., None] if al.ndim == 2 else al
            im = compose(rgb, al)
            bg = Image.new('RGBA', (W, H), BG)
            bg.alpha_composite(im)
            gif.append(bg.convert('RGB'))
    a, b = order[-1], order[0]
    for k in range(STEPS):
        t = k / float(STEPS)
        t = t * t * (3 - 2 * t)
        if t <= 0.5:
            rgb = warp(frames[a][0], flows[(a, b)], t)
            al = warp(frames[a][1], flows[(a, b)], t)
        else:
            rgb = warp(frames[b][0], flows[(b, a)], 1.0 - t)
            al = warp(frames[b][1], flows[(b, a)], 1.0 - t)
        al = al[..., None] if al.ndim == 2 else al
        im = compose(rgb, al)
        bg = Image.new('RGBA', (W, H), BG)
        bg.alpha_composite(im)
        gif.append(bg.convert('RGB'))
    gif[0].save(OUT, save_all=True, append_images=gif[1:], duration=DUR, loop=0,
                optimize=True)
    print('gif', OUT, len(gif), os.path.getsize(OUT))


if __name__ == '__main__':
    main()
