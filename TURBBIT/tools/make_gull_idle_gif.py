"""海鸥待机 GIF：两帧 + 挤压拉伸 + 缓沉滑翔。

只有 01（振翅上抬）和 02（滑翔/下压）两张原画。做法：
- 绕“身体质心”做纵向挤压/拉伸（不是图片中心，头和喙不会上下漂）；
- 上抬到顶压一点（蓄力），下压到底拉一点（被弹起），滑翔段缓慢归零；
- 滑翔用多帧缓沉曲线 + ±0.8° 轻侧倾，避免机械上下。
节奏：上抬 200 → 下压 150 → 到底压 50 →（第二轮）上抬 200 → 下压 190 →
收翅滑翔 ~6 帧 → 漂回高度。总约 1.57 s。
输出 screenshots/gull-idle.gif（520x400，天空底）。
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


def beak_anchor(im: Image.Image) -> tuple:
    """喙尖（最左侧的橙色像素）作锚点：两张原画的翅膀位置不同，
    alpha 质心会跟着翅膀质量漂，喙尖才是稳定的头部基准。"""
    a = np.asarray(im).astype(np.int16)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    m = (r > 170) & (g > 60) & (g < 200) & (b < 110) & (al > 120)
    ys, xs = np.nonzero(m)
    if len(xs) == 0:
        return (im.width * 0.5, im.height * 0.5)
    x0 = xs.min()
    sel = xs <= x0 + 3
    return (float(xs[sel].mean()), float(ys[sel].mean()))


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
    # (图, 毫秒, 上下位移, 旋转, sx, sy)
    # 去掉上下位移：纵向的“弹”只由挤压拉伸表达，身体保持稳定。
    # 滑翔段只留 ±0.8° 轻侧倾 + sy 缓慢归零，避免变成静止图。
    # 只把挤压留在扇翅那一拍（短、快），滑翔段体型恒定、不再缓慢收缩——
    # 之前 1.018→1.0 的慢收缩被读成“呼吸”。滑翔的活气改由绕喙尖的轻侧倾提供。
    # 随拍子的小幅起伏：下压产生升力 → 身体上抬 2 px；上抬回落 +1 px。
    # 幅度 1–2 px（预览 240 px 宽），游戏里约 1 px，只提供“活着”的感觉。
    # v3：托起略明显（下压 -2.5 px），上抬回 +1.5 px；
    # 再叠 ±0.6 px 的左右轻摆，和翅膀同步，读作“悬停时被风托着”。
    seq = [
        (a, 200, 1.5, 0.6, 0.0, 1.008, 0.990),
        (b, 150, -2.5, -0.6, 0.0, 0.990, 1.028),
        (b, 50, -2.5, -0.4, 0.0, 1.020, 0.968),
        (a, 200, 1.5, 0.6, 0.0, 1.008, 0.990),
        (b, 190, -1.8, -0.3, 0.0, 0.994, 1.018),
        (b, 90, -1.4, 0.0, 0.0, 1.0, 1.0),
        (b, 120, -1.1, 0.0, -0.4, 1.0, 1.0),
        (b, 120, -0.8, 0.0, -0.6, 1.0, 1.0),
        (b, 110, -0.6, 0.0, -0.7, 1.0, 1.0),
        (b, 110, -0.4, 0.0, -0.5, 1.0, 1.0),
        (b, 110, -0.2, 0.0, -0.2, 1.0, 1.0),
        (b, 120, 0.0, 0.0, 0.0, 1.0, 1.0),
    ]
    frames = []
    for im, _ms, bob, dx, rot, sx, sy in seq:
        d = prep(im, sx, sy, rot)
        ax, ay = beak_anchor(d)
        bg = sky().convert("RGBA")
        bg.alpha_composite(d, (int(round(W * 0.28 - ax + dx)),
                               int(round(H * 0.52 - ay + bob))))
        frames.append(bg.convert("RGB"))
    ms = [s[1] for s in seq]
    frames[0].save(os.path.join(OUT, "gull-idle.gif"), save_all=True,
                   append_images=frames[1:], duration=ms, loop=0, optimize=True)
    frames[0].save(os.path.join(OUT, "gull-idle-wechat.gif"), save_all=True,
                   append_images=frames[1:], duration=100, loop=0, optimize=True)
    print("saved", len(frames), "frames", ms)


if __name__ == "__main__":
    main()
