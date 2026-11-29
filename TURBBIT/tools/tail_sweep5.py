"""尾巴“往后拖”的候选扫描（2026-11-26，只读）。

在已批准的帧上做 旋转/缩放/平移，算两件事：
  · band：扇面露在身体轮廓外、且落在后脚那一带（rig y>=512）的像素（越少越好）；
  · vis ：壳背上方露出的像素（太少=尾巴看不见）。
用法：python tools/tail_sweep2.py
"""
import json
import math
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POSE = os.path.join(ROOT, "art_source", "pose", "pose4.json")
TEX = {
    "t_shell": "art_source/turtle/龟壳.png",
    "t_rear_fin": "art_source/turtle/后脚.png",
    "t_front_fin": "art_source/turtle/前脚.png",
}
SRC = os.path.join(ROOT, "assets/art/turtle_tail")
parts = {p["id"]: p for p in json.load(open(POSE, encoding="utf-8"))["parts"]}
X0, Y0 = 60, 380
W, H = 520, 300
BAND = 512


def affine(pid, root=None):
    p = parts[pid]
    s = float(p["s"])
    pv = [float(p["pivot"][0]), float(p["pivot"][1])]
    bx, by = float(p["x"]), float(p["y"])
    rot = -float(p["rot"])
    if root is not None:
        bx += (root[0] - pv[0]) * s
        by += (root[1] - pv[1]) * s
        pv = [root[0], root[1]]
    a = math.radians(rot)
    ca, sa = math.cos(a), math.sin(a)

    def inv(px, py):
        rx = px + X0 - bx
        ry = py + Y0 - by
        return pv[0] + (rx * ca + ry * sa) / s, pv[1] + (-rx * sa + ry * ca) / s

    o, ox, oy = inv(0, 0), inv(1, 0), inv(0, 1)
    return (ox[0] - o[0], oy[0] - o[0], o[0],
            ox[1] - o[1], oy[1] - o[1], o[1])


def mask(img, pid, root=None):
    return np.asarray(img.transform((W, H), Image.AFFINE, affine(pid, root),
                                    resample=Image.NEAREST))[:, :, 3] > 40


body = np.zeros((H, W), bool)
for pid in TEX:
    body |= mask(Image.open(os.path.join(ROOT, TEX[pid])).convert("RGBA"), pid)
rows = (np.arange(H) + Y0)[:, None]

FRAMES = [Image.open(os.path.join(SRC, "tail_rot_%02d.png" % i)).convert("RGBA")
          for i in (2, 3, 4, 5)]


def evaluate(rot, scale, dx, dy):
    band = vis = 0
    for im in FRAMES:
        o = im.rotate(rot, resample=Image.BICUBIC, center=(300.0, 318.0))
        if scale != 1.0:
            o = o.resize((int(o.width * scale), int(o.height * scale)), Image.LANCZOS)
        c = Image.new("RGBA", (396, 378), (0, 0, 0, 0))
        c.alpha_composite(o, (int(round(300 + dx - 300 * scale)),
                              int(round(318 + dy - 318 * scale))))
        m = mask(c, "t_tail", (300.0 + dx, 318.0 + dy))
        v = m & ~body
        vis += v.sum()
        band += (v & (rows >= BAND)).sum()
    return band, vis



import itertools
res = []
for scale in (0.90, 0.85, 0.80, 0.75):
    for dx in (-6, -4, -2, 0, 2, 4, 6, 8):
        for dy in (6, 8, 10, 12, 14, 16, 18, 20):
            band = vis = 0
            top = 9999
            for im in FRAMES:
                o = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
                c = Image.new("RGBA", (396, 378), (0, 0, 0, 0))
                c.alpha_composite(o, (int(round(300 + dx - 300 * scale)),
                                      int(round(318 + dy - 318 * scale))))
                m = mask(c, "t_tail", (300.0 + dx, 318.0 + dy))
                v = m & ~body
                vis += v.sum()
                band += (v & (rows >= BAND)).sum()
                ys, xs = np.where(v)
                if len(ys):
                    top = min(top, ys.min() + Y0)
            if band <= 60 and vis > 1200:
                res.append((top, band, vis, scale, dx, dy))
print("%-22s %5s %5s %6s" % ("scale,dx,dy", "topY", "band", "vis"))
for top, band, vis, scale, dx, dy in sorted(res, key=lambda t: (-t[0], t[3]*-1))[:24]:
    print("%-22s %5d %5d %6d" % ("%.2f,%d,%d" % (scale, dx, dy), top, band, vis))
