"""海鸥俯冲攻击（切换状态）预览 GIF。

待机（01/02）→ 挤压蓄力 → 换 03 俯冲（旋转 + 纵向拉伸）→ 锁定最低点 → 收回到滑翔。
两帧待机 + 一张俯冲，和三段切换同一种“嘎吱一下再换”的做法。
"""
import os

import numpy as np
from PIL import Image, ImageDraw

SRC = r"d:\GAMESTUDIO\TURBBIT\art_source\_incoming\gull_1124"
OUT = r"d:\GAMESTUDIO\TURBBIT\screenshots"
W, H = 520, 400
BODY_W = 240.0


def load(name: str) -> Image.Image:
    im = Image.open(os.path.join(SRC, name)).convert("RGBA")
    im = im.crop(im.split()[3].getbbox())
    k = BODY_W / float(im.width)
    return im.resize((int(round(im.width * k)), int(round(im.height * k))),
                     Image.LANCZOS)


def body_anchor(im: Image.Image) -> tuple:
    a = np.asarray(im)[..., 3].astype(np.float32)
    ys, xs = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    return (float((xs * a).sum() / a.sum()), float((ys * a).sum() / a.sum()))


def prep(im: Image.Image, sx: float, sy: float, rot: float) -> Image.Image:
    if abs(sx - 1.0) > 1e-4 or abs(sy - 1.0) > 1e-4:
        im = im.resize((max(1, int(round(im.width * sx))),
                        max(1, int(round(im.height * sy)))), Image.LANCZOS)
    if abs(rot) >= 0.01:
        im = im.rotate(rot, resample=Image.BICUBIC, expand=True)
    return im


def sky() -> Image.Image:
    im = Image.new("RGB", (W, H))
    dr = ImageDraw.Draw(im)
    for y in range(H):
        f = y / float(H)
        dr.rectangle([0, y, W, y + 1],
                     fill=(int(120 + 90 * f), int(190 + 40 * f), int(230 + 15 * f)))
    return im


def main() -> None:
    a = load("enemy_gull_01.png")
    b = load("enemy_gull_02.png")
    c = load("enemy_gull_03.png")
    # (图, 毫秒, 上下, 旋转, sx, sy)
    # 俯冲时重心随之下沉（+4 → +9 → +14 px），拉起再收回；
    # 所有帧都按身体重心放在画面正中央。
    seq = [
        (a, 180, 1.5, 0.0, 1.008, 0.990),    # 待机
        (b, 140, -2.0, 0.0, 0.990, 1.028),
        (b, 70, -2.0, 0.0, 1.060, 0.900),    # 蓄力：压扁
        (c, 80, 4.0, -8.0, 0.980, 1.060),    # 换俯冲：重心开始下沉
        (c, 90, 9.0, -18.0, 0.985, 1.075),
        (c, 140, 14.0, -26.0, 1.000, 1.090),  # 最低点
        (c, 220, 14.0, -26.0, 1.000, 1.090),
        (c, 100, 8.0, -18.0, 0.995, 1.060),  # 拉起
        (b, 120, -1.0, -6.0, 1.000, 1.020),
        (b, 160, -0.5, 0.0, 1.000, 1.000),   # 回到滑翔
    ]
    frames = []
    for im, _ms, bob, rot, sx, sy in seq:
        d = prep(im, sx, sy, rot)
        ax, ay = body_anchor(d)
        bg = sky().convert("RGBA")
        bg.alpha_composite(d, (int(round(W * 0.5 - ax)),
                               int(round(H * 0.50 - ay + bob))))
        frames.append(bg.convert("RGB"))
    ms = [s[1] for s in seq]
    frames[0].save(os.path.join(OUT, "gull-dive.gif"), save_all=True,
                   append_images=frames[1:], duration=ms, loop=0, optimize=True)
    print("saved", len(frames), "frames", ms, sum(ms))


if __name__ == "__main__":
    main()
