"""把 6 帧尾巴烘焙成游戏用的旋转帧（2026-11-26）。

用法：
    python tools/bake_tail_rot.py [angle] [k] [root_x] [root_y] [out_dir]

默认角度 48°、缩放 0.34、扇根落在 (300,318)，写进 assets/art/turtle_tail/。
候选版本可以给别的 out_dir（例如 screenshots/_tail_cand），先出 GIF 给制作人看，
不动游戏资源。
"""
import glob
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art_source/sheets/tail_1126")
BOX = (2080, 700, 2360, 1060)
ANGLE = float(sys.argv[1]) if len(sys.argv) > 1 else 48.0
K = float(sys.argv[2]) if len(sys.argv) > 2 else 0.34
ROOT_X = float(sys.argv[3]) if len(sys.argv) > 3 else 300.0
ROOT_Y = float(sys.argv[4]) if len(sys.argv) > 4 else 318.0
OUT = (sys.argv[5] if len(sys.argv) > 5
       else os.path.join(ROOT, "assets/art/turtle_tail"))
os.makedirs(OUT, exist_ok=True)

for i, p in enumerate(sorted(glob.glob(os.path.join(SRC, "*.png")))):
    im = Image.open(p).convert("RGBA").crop(BOX)
    a = np.asarray(im)[:, :, 3]
    ys, xs = np.where(a > 40)
    xmax = int(xs.max())
    sel = ys[xs >= xmax - 3]
    root = (xmax, float(sel.mean()))
    W, H = im.size
    big = Image.new("RGBA", (W * 2, H * 2), (0, 0, 0, 0))
    big.alpha_composite(im, (int(W - root[0]), int(H - root[1])))
    rot = big.rotate(ANGLE, resample=Image.BICUBIC, center=(W, H))
    rot = rot.resize((max(1, int(rot.width * K)), max(1, int(rot.height * K))),
                     Image.LANCZOS)
    canvas = Image.new("RGBA", (396, 378), (0, 0, 0, 0))
    canvas.alpha_composite(rot, (int(ROOT_X - rot.width / 2),
                                 int(ROOT_Y - rot.height / 2)))
    canvas.save(os.path.join(OUT, "tail_rot_%02d.png" % i))
print("baked", ANGLE, K, ROOT_X, ROOT_Y, "->", OUT)
