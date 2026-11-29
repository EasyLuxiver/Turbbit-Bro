"""把海鸥三帧烘成游戏用的对齐贴图。

三张原画在 1024 画布里的位置不同，直接居中绘制会让身体在姿态切换时跳动。
这里统一缩到 240 px 宽，并把“身体质心”放在 320x320 画布的正中心，
游戏里只要按同一个中心绘制，切换姿态时重心就不会位移。
"""
import os

import numpy as np
from PIL import Image

SRC = r"d:\GAMESTUDIO\TURBBIT\art_source\_incoming\gull_1124"
OUT = r"d:\GAMESTUDIO\TURBBIT\assets\art"
CANVAS = 320
ART_W = 240.0
NAMES = ["enemy_gull_01.png", "enemy_gull_02.png", "enemy_gull_03.png"]


def main() -> None:
    for i, name in enumerate(NAMES):
        im = Image.open(os.path.join(SRC, name)).convert("RGBA")
        im = im.crop(im.split()[3].getbbox())
        k = ART_W / float(im.width)
        im = im.resize((int(round(im.width * k)), int(round(im.height * k))),
                       Image.LANCZOS)
        a = np.asarray(im)[..., 3].astype(np.float32)
        ys, xs = np.mgrid[0:a.shape[0], 0:a.shape[1]]
        cx = float((xs * a).sum() / a.sum())
        cy = float((ys * a).sum() / a.sum())
        canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
        canvas.alpha_composite(im, (int(round(CANVAS / 2 - cx)),
                                    int(round(CANVAS / 2 - cy))))
        dst = os.path.join(OUT, "gull_1124_%02d_aligned.png" % (i + 1))
        canvas.save(dst)
        print(dst, "art", im.size, "centroid", round(cx, 1), round(cy, 1))


if __name__ == "__main__":
    main()
