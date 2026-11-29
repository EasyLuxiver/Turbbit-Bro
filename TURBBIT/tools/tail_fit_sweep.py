"""尾巴摆放小扫描（2026-11-26，只读）。

对一组 (scale, dx, dy) 试算：扇面有多少像素露在身体轮廓之外、且落在
后脚那一带（rig y >= 500）——那部分就是“超出后腿”。
目标是：后脚一带露出 0 像素，同时壳背上方还看得到尾巴。

用法：python tools/tail_fit_sweep.py
"""
import glob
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
BAND_Y = 500.0


def affine(pid, root=None):
    p = parts[pid]
    s = float(p["s"])
    pv = [float(p["pivot"][0]), float(p["pivot"][1])]
    bx, by = float(p["x"]), float(p["y"])
    if pid != "t_shell":
        bx = parts["t_shell"]["x"] + (p["x"] - parts["t_shell"]["x"])
        by = parts["t_shell"]["y"] + (p["y"] - parts["t_shell"]["y"])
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


body = np.zeros((H, W), bool)
for pid in TEX:
    im = Image.open(os.path.join(ROOT, TEX[pid])).convert("RGBA")
    body |= np.asarray(im.transform((W, H), Image.AFFINE, affine(pid),
                                    resample=Image.NEAREST))[:, :, 3] > 40

yy = np.arange(H) + Y0
grid_rows = yy[:, None]

print("%-22s %8s %8s %8s" % ("scale,dx,dy", "vis_all", "vis_low", "vis_high"))
for scale in (1.0, 0.95, 0.90, 0.85):
    for dx in (8, 12, 16, 20, 24):
        for dy in (-8, -4, 0, 4):
            rx, ry = 300.0 + dx, 318.0 + dy
            tot = low = high = 0
            for p in sorted(glob.glob(os.path.join(SRC, "tail_rot_*.png"))):
                im = Image.open(p).convert("RGBA")
                if scale != 1.0:
                    w, h = im.size
                    sc = im.resize((int(w * scale), int(h * scale)), Image.LANCZOS)
                    im = Image.new("RGBA", (396, 378), (0, 0, 0, 0))
                    im.alpha_composite(sc, (int(round(300 + dx - 300 * scale)),
                                            int(round(318 + dy - 318 * scale))))
                    rrx, rry = 300.0 + dx, 318.0 + dy
                else:
                    im2 = Image.new("RGBA", (396, 378), (0, 0, 0, 0))
                    im2.alpha_composite(im, (int(dx), int(dy)))
                    im = im2
                    rrx, rry = 300.0 + dx, 318.0 + dy
                m = np.asarray(im.transform((W, H), Image.AFFINE, affine("t_tail", (rrx, rry)),
                                            resample=Image.NEAREST))[:, :, 3] > 40
                vis = m & ~body
                tot += vis.sum()
                low += (vis & (grid_rows >= BAND_Y)).sum()
                high += (vis & (grid_rows < BAND_Y)).sum()
            print("%-22s %8d %8d %8d" % ("%.2f,%d,%d" % (scale, dx, dy), tot, low, high))
