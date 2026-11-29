"""乌龟尾巴两个方案的 GIF 预览（2026-11-27）。

背景：美术指出现在的旋转帧“插在壳上”——旋转中心在 (300,318)（尾尖侧），
而尾巴根在 (247,303)，所以根会在壳口里来回滑。两个方案都改成**绕尾巴根**：

  A 螺旋桨：绕根整圈转，6 帧 x60°，每帧再叠 2 个 20° 的淡影当运动模糊；
  B 摆尾：绕根 ±12°，3 帧「中 → 左 → 中 → 右」。

输出：screenshots/tail-spin-preview.gif / tail-sway-preview.gif
用法：python tools/tail_preview_gif.py
"""
import json
import math
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POSE = os.path.join(ROOT, "art_source", "pose", "pose4.json")
TAIL = os.path.join(ROOT, "art_source", "turtle", "尾巴.png")
SHELL = os.path.join(ROOT, "art_source", "turtle", "龟壳.png")
REAR = os.path.join(ROOT, "art_source", "turtle", "后脚.png")
OUT_DIR = os.path.join(ROOT, "screenshots")

# 尾巴根（画布坐标）：原尾巴最右端（贴着壳的那一头，最粗处之后收口的位置）。
# 之前用了最左端 (247,303)——那是尾巴尖，转起来当然不对。
TAIL_ROOT = (296.0, 324.0)
SS = 2.0

parts = {p["id"]: p for p in json.load(open(POSE, encoding="utf-8"))["parts"]}


def chain_pos(pid):
    if pid == "t_shell":
        p = parts[pid]
        return (float(p["x"]), float(p["y"])), -float(p["rot"])
    chain, cur = [], pid
    parent_of = {"t_neck": "t_shell", "t_head": "t_neck",
                 "t_face_eyes": "t_head", "t_face_mouth": "t_head"}
    while cur != "t_shell":
        chain.append(cur)
        cur = parent_of.get(cur, "t_shell")
    pos, rot = chain_pos("t_shell")
    for c in reversed(chain):
        cp = parts[c]
        pp = parts[parent_of.get(c, "t_shell")]
        rel = (float(cp["x"]) - float(pp["x"]), float(cp["y"]) - float(pp["y"]))
        a = math.radians(-float(pp["rot"]))
        rel = (rel[0] * math.cos(a) - rel[1] * math.sin(a),
               rel[0] * math.sin(a) + rel[1] * math.cos(a))
        pos = (pos[0] + rel[0], pos[1] + rel[1])
        rot = rot + (-float(cp["rot"])) - (-float(pp["rot"]))
    return pos, rot


def affine(pid, origin_rig):
    p = parts[pid]
    (bx, by), rot = chain_pos(pid)
    s = float(p["s"])
    pv = (float(p["pivot"][0]), float(p["pivot"][1]))
    a = math.radians(rot)
    ca, sa = math.cos(a), math.sin(a)

    def inv(px, py):
        rx = px / SS + origin_rig[0] - bx
        ry = py / SS + origin_rig[1] - by
        dx = rx * ca + ry * sa
        dy = -rx * sa + ry * ca
        return pv[0] + dx / s, pv[1] + dy / s

    o, ax, ay = inv(0, 0), inv(1, 0), inv(0, 1)
    return (ax[0] - o[0], ay[0] - o[0], o[0],
            ax[1] - o[1], ay[1] - o[1], o[1])


def rotate_tail(im: Image.Image, deg: float) -> Image.Image:
    """绕尾巴根旋转整张画布（画布尺寸不变，根钉死）。"""
    cx, cy = TAIL_ROOT
    return im.rotate(deg, resample=Image.BICUBIC, center=(cx, cy))


def build_frame(deg: float, smear: bool) -> Image.Image:
    # 取景：壳后缘 + 后脚 + 尾巴这一块
    lo = (100.0, 300.0)
    hi = (330.0, 560.0)
    w = int((hi[0] - lo[0]) * SS)
    h = int((hi[1] - lo[1]) * SS)
    base = Image.new("RGBA", (w, h), (198, 228, 246, 255))
    shell = Image.open(SHELL).convert("RGBA")
    rear = Image.open(REAR).convert("RGBA")
    tail = Image.open(TAIL).convert("RGBA")
    # 叠层按游戏 z 序：尾巴(0) → 后脚(2) → 龟壳(5)，壳负责遮住尾巴根。
    tail_r = rotate_tail(tail, deg)
    if smear:
        # 运动模糊：前后各叠一层 18° 的淡影
        for off, alpha in ((-18.0, 90), (18.0, 90)):
            ghost = rotate_tail(tail, deg + off)
            ghost.putalpha(ghost.split()[3].point(lambda v: int(v * alpha / 255)))
            base.alpha_composite(ghost.transform((w, h), Image.AFFINE,
                                                 affine("t_tail", lo), resample=Image.BICUBIC))
    base.alpha_composite(tail_r.transform((w, h), Image.AFFINE,
                                          affine("t_tail", lo), resample=Image.BICUBIC))
    base.alpha_composite(rear.transform((w, h), Image.AFFINE,
                                        affine("t_rear_fin", lo), resample=Image.BICUBIC))
    base.alpha_composite(shell.transform((w, h), Image.AFFINE,
                                         affine("t_shell", lo), resample=Image.BICUBIC))
    return base


def main() -> None:
    # A 螺旋桨：6 帧 x60°，带拖影
    frames_a = []
    for i in range(6):
        img = build_frame(i * 60.0, True)
        # 拖影是画在尾巴整张画布上的，alpha 叠加后整体压一下更顺
        frames_a.append(img.convert("RGB").quantize(colors=128))
    frames_a[0].save(os.path.join(OUT_DIR, "tail-spin-preview.gif"),
                     save_all=True, append_images=frames_a[1:],
                     duration=110, loop=0, optimize=True)
    # B 摆尾：中/左/右 + 回中
    seq = [0.0, 12.0, 0.0, -12.0]
    frames_b = [build_frame(d, False).convert("RGB").quantize(colors=128) for d in seq]
    frames_b[0].save(os.path.join(OUT_DIR, "tail-sway-preview.gif"),
                     save_all=True, append_images=frames_b[1:],
                     duration=170, loop=0, optimize=True)
    for p in ("tail-spin-preview.gif", "tail-sway-preview.gif"):
        print(p, os.path.getsize(os.path.join(OUT_DIR, p)), "bytes")


if __name__ == "__main__":
    main()
