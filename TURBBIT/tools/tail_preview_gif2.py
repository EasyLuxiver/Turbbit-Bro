"""乌龟尾巴 B 方案（摆尾）预览——用制作人 2026-11-27 给的新尾巴帧。

素材：尾巴_0002.zip → _audition/2026-11-27/tail_0002/frame_0..5.png
      （4041x2191 全画布，尾巴根在上端、尾巴尖在下端，6 帧摆动）
叠层（按游戏里的 z 序，低→高）：尾巴 → 后脚 → 龟壳
    （上一版把尾巴画在最上面，所以“透视叠层不对”。）

尾巴根的落点沿用原尾巴在 rig 里的位置 (137,455)，长度按原尾巴的可见长度
（约 100 rig px）缩放；两个数字都在下面的常量里，好调。

输出：screenshots/tail-sway-preview.gif
用法：python tools/tail_preview_gif2.py
"""
import json
import math
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POSE = os.path.join(ROOT, "art_source", "pose", "pose4.json")
FRAMES_DIR = os.path.join(ROOT, "_audition", "2026-11-27", "tail_0002")
SHELL = os.path.join(ROOT, "art_source", "turtle", "龟壳.png")
REAR = os.path.join(ROOT, "art_source", "turtle", "后脚.png")
OUT = os.path.join(ROOT, "screenshots", "tail-sway-preview.gif")

SS = 2.0
CROP_LO = (110.0, 330.0)
CROP_HI = (350.0, 700.0)
# 尾巴根在 rig 里的落点：放进壳的轮廓内（壳后缘 x174，底边 y 随 x 上升），
# 这样上半截被壳挡住，只有下半截露出来——和游戏里的叠层（尾 0 / 后脚 2 / 壳 5）一致。
ROOT_AT = (212.0, 506.0)
# 新尾巴内容高度 233 画布像素 → 目标 130 rig 像素（根在壳内，露出的部分约一半）
TAIL_SCALE = 130.0 / 233.0
# 新帧的公共裁切框（6 帧并集，保证帧间不抖）
BOX = (2160, 765, 2325, 1010)

parts = {p["id"]: p for p in json.load(open(POSE, encoding="utf-8"))["parts"]}


def chain_pos(pid):
    if pid == "t_shell":
        p = parts[pid]
        return (float(p["x"]), float(p["y"])), -float(p["rot"])
    parent_of = {"t_neck": "t_shell", "t_head": "t_neck",
                 "t_face_eyes": "t_head", "t_face_mouth": "t_head"}
    chain, cur = [], pid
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


def build_frame(i: int) -> Image.Image:
    w = int((CROP_HI[0] - CROP_LO[0]) * SS)
    h = int((CROP_HI[1] - CROP_LO[1]) * SS)
    base = Image.new("RGBA", (w, h), (198, 228, 246, 255))
    shell = Image.open(SHELL).convert("RGBA")
    rear = Image.open(REAR).convert("RGBA")
    tail = Image.open(os.path.join(FRAMES_DIR, "frame_%d.png" % i)).convert("RGBA")
    tail = tail.crop(BOX)
    # 缩放后根（内容上端中点）对到 ROOT_AT
    tw = int(round(tail.width * TAIL_SCALE))
    th = int(round(tail.height * TAIL_SCALE))
    tail = tail.resize((tw, th), Image.LANCZOS)
    root_x = ROOT_AT[0] - tail.width * 0.5
    root_y = ROOT_AT[1]
    # 1) 尾巴（最底层）
    base.alpha_composite(tail, (int(root_x * SS - (CROP_LO[0] * SS)),
        int(root_y * SS - (CROP_LO[1] * SS))))
    # 2) 后脚
    base.alpha_composite(rear.transform((w, h), Image.AFFINE,
                                        affine("t_rear_fin", CROP_LO), resample=Image.BICUBIC))
    # 3) 龟壳（最上层）
    base.alpha_composite(shell.transform((w, h), Image.AFFINE,
                                         affine("t_shell", CROP_LO), resample=Image.BICUBIC))
    return base


def main() -> None:
    frames = [build_frame(i).convert("RGB").quantize(colors=128) for i in range(6)]
    frames[0].save(OUT, save_all=True, append_images=frames[1:],
                   duration=120, loop=0, optimize=True)
    print(OUT, os.path.getsize(OUT), "bytes", len(frames), "frames")


if __name__ == "__main__":
    main()
