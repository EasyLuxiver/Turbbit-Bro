"""乌龟游动尾巴的预览 GIF（2026-11-26，候选版本，不碰游戏资源）。

按游戏里的摆放（pose4.json）合成乌龟，只换尾巴帧，并按“修正后”的旋转中心
（扇根 300,318，而不是 pose 里的 250,315）叠 ±7° 摆动，看圆圈是否贴壳、
外沿是否越过后脚。

用法：
    python tools/tail_swim_preview.py <tail_frames_dir> <out.gif> [ms_per_step]

输出：默认 screenshots/turtle-tail-ingame-preview.gif
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POSE = os.path.join(ROOT, "art_source", "pose", "pose4.json")
TAIL_DIR = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
    ROOT, "screenshots", "_tail_cand")
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(
    ROOT, "screenshots", "turtle-tail-ingame-preview.gif")
STEP_MS = int(sys.argv[3]) if len(sys.argv) > 3 else 140
SWAY = float(os.environ.get("TAIL_SWAY", 7.0))
SPIN = float(os.environ.get("TAIL_SPIN", 0.0))


def step_in_cycle(step: int) -> float:
    # 0,1,2,3,2,1 循环：叶尖一路往左上再回来
    return float([0, 1, 2, 3, 2, 1][step % 6])

TEX = {
    "t_shell": "art_source/turtle/龟壳.png",
    "t_neck": "art_source/turtle/乌龟脖子与龟壳连接出补缝隙.png",
    "t_head": "art_source/turtle/乌龟头.png",
    "t_rear_fin": "art_source/turtle/后脚.png",
    "t_front_fin": "art_source/turtle/前脚.png",
}
BG = (198, 228, 246, 255)
W, H = 760, 460
ORDER = [2, 3, 4, 5, 4, 3]
if os.environ.get("TAIL_REVERSE", "0") == "1":
    ORDER = list(reversed(ORDER))
ROOT_CANVAS = (float(os.environ.get("TAIL_ROOT_X", 300.0)),
               float(os.environ.get("TAIL_ROOT_Y", 318.0)))

parts = {p["id"]: p for p in json.load(open(POSE, encoding="utf-8"))["parts"]}


def screen_rot(p):
    return -float(p["rot"])


def bone_xform(pid):
    if pid == "t_shell":
        p = parts[pid]
        return (float(p["x"]), float(p["y"])), screen_rot(p)
    chain = []
    cur = pid
    while cur != "t_shell":
        chain.append(cur)
        cur = {"t_neck": "t_shell", "t_head": "t_neck"}.get(cur, "t_shell")
    pos, rot = bone_xform("t_shell")
    for c in reversed(chain):
        cp = parts[c]
        par = {"t_neck": "t_shell", "t_head": "t_neck"}.get(c, "t_shell")
        pp = parts[par]
        rel = (float(cp["x"]) - float(pp["x"]), float(cp["y"]) - float(pp["y"]))
        a = math.radians(-screen_rot(pp))
        rel = (rel[0] * math.cos(a) - rel[1] * math.sin(a),
               rel[0] * math.sin(a) + rel[1] * math.cos(a))
        pos = (pos[0] + rel[0], pos[1] + rel[1])
        rot = rot + screen_rot(cp) - screen_rot(pp)
    if pid == "t_shell":
        rot = screen_rot(parts[pid])
    return pos, rot


# 取景按壳+后脚+尾巴
bounds = []
for pid in list(TEX) + ["t_tail"]:
    p = parts[pid]
    (bx0, by0), rot0 = bone_xform(pid)
    a0 = math.radians(rot0)
    fn = TEX.get(pid)
    t = Image.open(os.path.join(ROOT, fn)).convert("RGBA") if fn else Image.open(
        os.path.join(TAIL_DIR, "tail_rot_04.png")).convert("RGBA")
    bb = t.split()[3].getbbox()
    for qx in (bb[0], bb[2]):
        for qy in (bb[1], bb[3]):
            dx = (qx - float(p["pivot"][0])) * float(p["s"])
            dy = (qy - float(p["pivot"][1])) * float(p["s"])
            bounds.append((bx0 + dx * math.cos(a0) - dy * math.sin(a0),
                           by0 + dx * math.sin(a0) + dy * math.cos(a0)))
minx = min(b[0] for b in bounds) - 30
maxx = max(b[0] for b in bounds) + 30
miny = min(b[1] for b in bounds) - 100
maxy = max(b[1] for b in bounds) + 30
SC = min(W / (maxx - minx), H / (maxy - miny))
OX, OY = minx, miny


def make_affine(bx, by, rot_deg, s, pv):
    a = math.radians(rot_deg)
    ca, sa = math.cos(a), math.sin(a)

    def inv(px, py):
        rx = px / SC + OX - bx
        ry = py / SC + OY - by
        dx = rx * ca + ry * sa
        dy = -rx * sa + ry * ca
        return pv[0] + dx / s, pv[1] + dy / s

    o = inv(0, 0)
    ox = inv(1, 0)
    oy = inv(0, 1)
    return (ox[0] - o[0], oy[0] - o[0], o[0],
            ox[1] - o[1], oy[1] - o[1], o[1])


def draw_part(dst, img, pid, extra_rot=0.0, pivot_override=None):
    p = parts[pid]
    (bx, by), rot = bone_xform(pid)
    s = float(p["s"])
    pv = (float(p["pivot"][0]), float(p["pivot"][1]))
    if pivot_override is not None:
        # 旋转中心改到扇根：bone 也跟到扇根，贴图位置不变
        shift = (pivot_override[0] - pv[0], pivot_override[1] - pv[1])
        bx += shift[0] * s
        by += shift[1] * s
        pv = pivot_override
    coeffs = make_affine(bx, by, rot + extra_rot, s, pv)
    dst.alpha_composite(img.transform(dst.size, Image.AFFINE, coeffs,
                                      resample=Image.BICUBIC))


frames = []
t_accum = 0.0
seq = [-1] + ORDER * 3
for step, idx in enumerate(seq):
    canvas = Image.new("RGBA", (W, H), BG)
    if idx < 0:
        tex = Image.open(os.path.join(ROOT, "art_source/turtle/尾巴.png")).convert("RGBA")
        draw_part(canvas, tex, "t_tail")
    else:
        tex = Image.open(os.path.join(TAIL_DIR, "tail_rot_%02d.png" % idx)).convert("RGBA")
        # SPIN：整片叶子绕扇根的真实转动（负=逆时针=叶尖往左上）
        sway = SWAY * math.sin(t_accum * 3.2) + SPIN * step_in_cycle(step)
        draw_part(canvas, tex, "t_tail", extra_rot=sway,
                  pivot_override=ROOT_CANVAS)
        t_accum += 0.18
    for pid in ("t_rear_fin", "t_front_fin", "t_shell"):
        draw_part(canvas, Image.open(os.path.join(ROOT, TEX[pid])).convert("RGBA"), pid)
    frames.append(canvas.convert("RGB"))

frames[0].save(OUT, save_all=True, append_images=frames[1:],
               duration=STEP_MS, loop=0, optimize=True)
print("saved", OUT, len(frames), frames[0].size, "SC", round(SC, 2))

# 量一下：候选帧外沿到壳要 / 腿边
tp = parts["t_tail"]
(bx, by), _ = bone_xform("t_tail")
s = float(tp["s"])
root_rig = (bx + (ROOT_CANVAS[0] - 250.0) * s, by + (ROOT_CANVAS[1] - 315.0) * s)
shell_bb = Image.open(os.path.join(ROOT, TEX["t_shell"])).convert("RGBA").split()[3].getbbox()
shell_left = float(parts["t_shell"]["x"]) + (shell_bb[0] - float(parts["t_shell"]["pivot"][0])) * 2.0
rear = Image.open(os.path.join(ROOT, TEX["t_rear_fin"])).convert("RGBA").split()[3].getbbox()
# 后脚最左点（含 11° 旋转），用 4 个角算
rp = parts["t_rear_fin"]
(rbx, rby), rrot = bone_xform("t_rear_fin")
ra = math.radians(rrot)
rl = 1e9
for qx in (rear[0], rear[2]):
    for qy in (rear[1], rear[3]):
        dx = (qx - float(rp["pivot"][0])) * float(rp["s"])
        dy = (qy - float(rp["pivot"][1])) * float(rp["s"])
        rl = min(rl, rbx + dx * math.cos(ra) - dy * math.sin(ra))
print("rig: fan root x %.1f  shell left %.1f  rear-leg left %.1f" % (root_rig[0], shell_left, rl))
for i in range(6):
    im = Image.open(os.path.join(TAIL_DIR, "tail_rot_%02d.png" % i)).convert("RGBA")
    a = np.asarray(im)[:, :, 3] > 40
    ys, xs = np.where(a)
    d = np.hypot(xs - ROOT_CANVAS[0], ys - ROOT_CANVAS[1]) * s
    print("frame %d maxR %.1f rig  reach x %.1f  (leg %.1f, shell %.1f)"
          % (i, d.max(), root_rig[0] - d.max(), rl, shell_left))
