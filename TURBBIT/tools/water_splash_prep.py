"""把制作人给的浪花两张图裁成游戏用的小图（2026-11-26）。

源：art_source/sheets/浪花1.png、浪花2.png（1920x1080，内容只有中间一小块）
处理：
  1. 按 alpha>8 裁到内容框，四周留 4 px；
  2. 水平镜像——游戏里是往右走，水花要往左甩；
  3. 按亮度重新上色：墨线 → 水的暗色，白色水花 → 浪沫的浅青，
     这样落在深蓝水面上不会像贴上去的一团白（制作人 2026-11-26 反馈）。
输出：assets/art/water/splash_1.png / splash_2.png
用法：python tools/water_splash_prep.py
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art_source", "sheets")
OUT = os.path.join(ROOT, "assets", "art", "water")
PAD = 4


## 游戏里的水：暗部 (12,40,65)，水面浪沫 (198,228,246)。
INK = (14, 34, 52)
FOAM = (206, 238, 248)


def recolor(im: Image.Image) -> Image.Image:
    a = np.array(im).astype(np.float32)
    lum = (a[..., :3] @ np.array([0.299, 0.587, 0.114], dtype=np.float32)) / 255.0
    # 平滑一下亮度分布，别让墨线边缘出现硬台阶。
    k = np.clip((lum - 0.18) / 0.55, 0.0, 1.0)
    k = k * k * (3.0 - 2.0 * k)
    ink = np.array(INK, dtype=np.float32)
    foam = np.array(FOAM, dtype=np.float32)
    rgb = ink[None, None, :] * (1.0 - k[..., None]) + foam[None, None, :] * k[..., None]
    out = np.dstack([rgb, a[..., 3]]).clip(0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def prep(name: str) -> str:
    im = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
    a = np.array(im)
    ys, xs = np.nonzero(a[..., 3] > 8)
    if len(xs) == 0:
        raise SystemExit("empty alpha: " + name)
    x0 = max(int(xs.min()) - PAD, 0)
    y0 = max(int(ys.min()) - PAD, 0)
    x1 = min(int(xs.max()) + 1 + PAD, im.width)
    y1 = min(int(ys.max()) + 1 + PAD, im.height)
    cut = im.crop((x0, y0, x1, y1))
    cut = cut.transpose(Image.FLIP_LEFT_RIGHT)
    cut = recolor(cut)
    os.makedirs(OUT, exist_ok=True)
    dst = os.path.join(OUT, name.replace("浪花", "splash_") + ".png")
    cut.save(dst)
    print("%s -> %s  %dx%d" % (name, os.path.relpath(dst, ROOT), cut.width, cut.height))
    return dst


if __name__ == "__main__":
    for n in ("浪花1", "浪花2"):
        prep(n)
