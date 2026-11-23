"""Three-frame octopus -> smooth in-betweens using dense optical flow.

For each neighbouring pair we compute Farneback flow A->B and B->A, warp both
toward the middle with premultiplied alpha, and blend. Ping-pong order 1-2-3-2.
"""
import os
import numpy as np
import cv2
from PIL import Image, ImageFilter

SRC = r'd:\GAMESTUDIO\TURBBIT\art_source\octopus\章鱼障碍物'
OUT = r'd:\GAMESTUDIO\TURBBIT\screenshots\octopus-flow.gif'
NAMES = ['obst_octopus_tentacle.png', 'obst_octopus_tentacle2.png',
         'obst_octopus_tentacle3.png']
BOX = (437, 150, 1081, 1399)
W, H = 258, 500
BG = (216, 222, 226, 255)
STEPS = 10
DUR = 40


def clean(path):
    im = Image.open(path).crop(BOX).resize((W, H), Image.LANCZOS).convert('RGBA')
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


def to_arrays(im):
    arr = np.array(im, dtype=np.float32) / 255.0
    alpha = arr[..., 3:4]
    rgb = arr[..., :3] * alpha  # premultiplied
    gray = (rgb * 255).sum(axis=2) / 3.0
    gray = np.clip(gray + (1.0 - alpha[..., 0]) * 180.0, 0, 255).astype(np.uint8)
    return rgb, alpha, gray


def warp(arr, flow, t):
    h, w = flow.shape[:2]
    gx, gy = np.meshgrid(np.arange(w), np.arange(h))
    mx = (gx - flow[..., 0] * t).astype(np.float32)
    my = (gy - flow[..., 1] * t).astype(np.float32)
    return cv2.remap(arr, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)


def blend_pair(A, B, t):
    rgbA, aA, gA = A
    rgbB, aB, gB = B
    fAB = cv2.calcOpticalFlowFarneback(gA, gB, None, 0.5, 4, 21, 3, 5, 1.2, 0)
    fBA = cv2.calcOpticalFlowFarneback(gB, gA, None, 0.5, 4, 21, 3, 5, 1.2, 0)
    # 单源形变，避免两帧叠加出鬼影：前半段推 A，后半段拉 B。
    if t <= 0.5:
        rgb = warp(rgbA, fAB, t)
        al = warp(aA, fAB, t)
    else:
        rgb = warp(rgbB, fBA, 1.0 - t)
        al = warp(aB, fBA, 1.0 - t)
    al = al[..., None] if al.ndim == 2 else al
    rgb = rgb / np.maximum(al, 1e-4)
    rgb = np.clip(rgb, 0, 1)
    out = np.concatenate([rgb, al], axis=2)
    return (rgb, al, None)


def to_image(arr):
    rgb, al, _ = arr
    out = np.concatenate([np.clip(rgb, 0, 1), np.clip(al, 0, 1)], axis=2)
    return Image.fromarray((out * 255).astype(np.uint8), 'RGBA')


def main():
    frames = [clean(os.path.join(SRC, n)) for n in NAMES]
    arrs = [to_arrays(f) for f in frames]
    order = [0, 1, 2, 1]
    seq = []
    for i in range(len(order) - 1):
        a, b = order[i], order[i + 1]
        for k in range(STEPS):
            t = k / float(STEPS)
            seq.append(blend_pair(arrs[a], arrs[b], t))
    a, b = order[-1], order[0]
    for k in range(STEPS):
        t = k / float(STEPS)
        seq.append(blend_pair(arrs[a], arrs[b], t))

    gif = []
    for s in seq:
        im = to_image(s)
        bg = Image.new('RGBA', (W, H), BG)
        bg.alpha_composite(im)
        gif.append(bg.convert('RGB'))
    gif[0].save(OUT, save_all=True, append_images=gif[1:], duration=DUR,
                loop=0, optimize=True)
    print('gif', OUT, len(gif), os.path.getsize(OUT))


if __name__ == '__main__':
    main()
