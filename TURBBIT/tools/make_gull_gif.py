"""海鸥预览 GIF：01/02 交叉淡化盘旋（连续振翅）→ 03 俯冲收尾。

游戏里盘旋也是按同一条余弦曲线混合两帧，GIF 只是把同样的混合烘焙出来。
"""
import math
import os
from PIL import Image, ImageDraw

SRC = r"d:\GAMESTUDIO\TURBBIT\art_source\_incoming\gull_1124"
OUT = r"d:\GAMESTUDIO\TURBBIT\screenshots"
W, H = 520, 400
HOVER_W = 220.0
DIVE_W = 240.0


def load(name: str, width: float) -> Image.Image:
    im = Image.open(os.path.join(SRC, name)).convert("RGBA")
    im = im.crop(im.split()[3].getbbox())
    k = width / float(im.width)
    return im.resize((int(round(im.width * k)), int(round(im.height * k))),
                     Image.LANCZOS)


def sky() -> Image.Image:
    im = Image.new("RGB", (W, H))
    dr = ImageDraw.Draw(im)
    for y in range(H):
        f = y / float(H)
        dr.rectangle([0, y, W, y + 1],
                     fill=(int(120 + 90 * f), int(190 + 40 * f), int(230 + 15 * f)))
    return im


def composite(base: Image.Image, im: Image.Image, alpha: float,
        bob: float = 0.0) -> None:
    if alpha <= 0.01:
        return
    a = im.split()[3].point(lambda v: int(v * alpha))
    layer = im.copy()
    layer.putalpha(a)
    base.paste(layer, ((W - im.width) // 2, (H - im.height) // 2 + int(bob)),
               layer)


def main() -> None:
    a = load("enemy_gull_01.png", HOVER_W)
    b = load("enemy_gull_02.png", HOVER_W)
    frames, ms = [], []
    n = 8
    for i in range(n):
        im = a if i % 2 == 0 else b
        bob = 2.0 if i % 2 == 0 else -2.0
        frame = sky().convert("RGBA")
        composite(frame, im, 1.0, bob)
        frames.append(frame.convert("RGB"))
        ms.append(200)
    frames[0].save(os.path.join(OUT, "gull-1124-preview.gif"), save_all=True,
                   append_images=frames[1:], duration=ms, loop=0, optimize=True)
    frames[0].save(os.path.join(OUT, "gull-1124-wechat.gif"), save_all=True,
                   append_images=frames[-2:], duration=[110] * (len(frames) - 2) + [600],
                   loop=0, optimize=True)
    print("saved", len(frames), "frames")


if __name__ == "__main__":
    main()
