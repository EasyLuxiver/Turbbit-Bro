"""把 11.24 河豚六张姿势烘成游戏用的 4 张关键图（480x360，身体底边 y=303）。

沿用旧丝滑帧的画布约定：480x360、身体底边 303/360、最大身体高 245 px，
这样 race.gd 里 PUFFER_BODY_BOTTOM_FRAC 和画布高度换算都不用改。
四张关键图：小(0.92) / 561 / 600 / 671，等比换到 186 / 205 / 219 / 245；
过冲、回落都靠游戏里的实时缩放，不再烘更多图。
"""
import os
from PIL import Image

ROOT = r"d:\GAMESTUDIO\TURBBIT"
SRC = os.path.join(ROOT, "art_source", "_incoming", "puffer1124c")
OUT = os.path.join(ROOT, "assets", "art")
CANVAS_W, CANVAS_H = 480, 360
BASE_Y = 303
MAX_BODY_H = 245.0

# 1168 画布相对高度（3/4.5 已换算）；起点取第 1 张的 0.92。
REL = [552.0 * 0.92, 561.0, 600.0, 868.0 * 1168.0 / 1552.0]
POSES = ["obst_puffer1.png", "obst_puffer2.png", "obst_puffer4.png", "obst_puffer5.png"]
FACTOR = MAX_BODY_H / REL[-1]


def main() -> None:
    for i, (name, rel) in enumerate(zip(POSES, REL)):
        im = Image.open(os.path.join(SRC, name)).convert("RGBA")
        im = im.crop(im.split()[3].getbbox())
        h = max(1, int(round(rel * FACTOR)))
        k = h / float(im.height)
        im = im.resize((max(1, int(round(im.width * k))), h), Image.LANCZOS)
        canvas = Image.new("RGBA", (CANVAS_W, CANVAS_H), (0, 0, 0, 0))
        canvas.alpha_composite(im, (CANVAS_W // 2 - im.width // 2, BASE_Y - im.height))
        dst = os.path.join(OUT, "puffer1124_%02d.png" % i)
        canvas.save(dst)
        bb = canvas.split()[3].getbbox()
        print(dst, "body", bb[2] - bb[0], "x", bb[3] - bb[1], "bbox", bb)


if __name__ == "__main__":
    main()
