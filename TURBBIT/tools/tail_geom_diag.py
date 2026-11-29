"""尾巴旋转几何诊断（2026-11-26，只读）。

把乌龟拆件按 pose4.json 合成到一张图上，并把尾巴扇面染成半透明红、
画出旋转中心和后脚轮廓，用来看清：
  · 旋转中心离锥壳后缘多远；
  · 扇面扫出的边有没有越过锥壳 / 后脚。
只读，不改任何资源。输出 screenshots/_diag_tail_geom.png
"""
import json
import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POSE = os.path.join(ROOT, "art_source", "pose", "pose4.json")
TEX = {
    "t_shell": "art_source/turtle/龟壳.png",
    "t_neck": "art_source/turtle/乌龟脖子与龟壳连接出补缝隙.png",
    "t_head": "art_source/turtle/乌龟头.png",
    "t_rear_fin": "art_source/turtle/后脚.png",
    "t_front_fin": "art_source/turtle/前脚.png",
}
TAIL_FRAME = "assets/art/turtle_tail/tail_rot_04.png"
OUT = os.path.join(ROOT, "screenshots", "_diag_tail_geom.png")
W, H = 900, 560

parts = {p["id"]: p for p in json.load(open(POSE, encoding="utf-8"))["parts"]}


def screen_rot(p):
    return -float(p["rot"])


def bone_xform(pid):
    p = parts[pid]
    sr = screen_rot(p)
    if pid == "t_shell":
        return (float(p["x"]), float(p["y"])), sr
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
        pr = screen_rot(pp)
        a = math.radians(-pr)
        rel = (rel[0] * math.cos(a) - rel[1] * math.sin(a),
               rel[0] * math.sin(a) + rel[1] * math.cos(a))
        pos = (pos[0] + rel[0], pos[1] + rel[1])
        rot = rot + screen_rot(cp) - pr
    p2 = parts[pid]
    rot = screen_rot(p2) if pid == "t_shell" else rot
    return pos, rot


def place(canvas, img, pid, scale, origin):
    p = parts[pid]
    (bx, by), rot = bone_xform(pid)
    s = float(p["s"])
    pv = (float(p["pivot"][0]), float(p["pivot"][1]))
    a = math.radians(rot)
    ca, sa = math.cos(a), math.sin(a)

    def inv(px, py):
        rx = px / scale + origin[0] - bx
        ry = py / scale + origin[1] - by
        dx = rx * ca + ry * sa
        dy = -rx * sa + ry * ca
        return pv[0] + dx / s, pv[1] + dy / s

    o = inv(0, 0)
    ox = inv(1, 0)
    oy = inv(0, 1)
    coeffs = (ox[0] - o[0], oy[0] - o[0], o[0],
              ox[1] - o[1], oy[1] - o[1], o[1])
    canvas.alpha_composite(img.transform(canvas.size, Image.AFFINE, coeffs,
                                        resample=Image.BICUBIC))


def rig_to_px(r, scale, origin):
    return ((r[0] - origin[0]) * scale, (r[1] - origin[1]) * scale)


# 取景：壳 + 后脚 + 尾巴（含旋转半径）
bounds = []
for pid in ("t_shell", "t_rear_fin", "t_front_fin"):
    p = parts[pid]
    (bx0, by0), rot0 = bone_xform(pid)
    a0 = math.radians(rot0)
    t = Image.open(os.path.join(ROOT, TEX[pid])).convert("RGBA")
    bb = t.split()[3].getbbox()
    for qx in (bb[0], bb[2]):
        for qy in (bb[1], bb[3]):
            dx = (qx - float(p["pivot"][0])) * float(p["s"])
            dy = (qy - float(p["pivot"][1])) * float(p["s"])
            bounds.append((bx0 + dx * math.cos(a0) - dy * math.sin(a0),
                           by0 + dx * math.sin(a0) + dy * math.cos(a0)))
minx = min(b[0] for b in bounds) - 150
maxx = max(b[0] for b in bounds) + 20
miny = min(b[1] for b in bounds) - 110
maxy = max(b[1] for b in bounds) + 20
SC = min(W / (maxx - minx), H / (maxy - miny))
ORIGIN = (minx, miny)

canvas = Image.new("RGBA", (W, H), (198, 228, 246, 255))
tail = Image.open(os.path.join(ROOT, TAIL_FRAME)).convert("RGBA")
place(canvas, tail, "t_tail", SC, ORIGIN)
# 尾巴染色（保留 alpha 轮廓）
tint = Image.new("RGBA", canvas.size, (255, 60, 60, 0))
tint.putalpha(canvas.split()[3].point(lambda v: int(v * 0.55)))
canvas = Image.alpha_composite(canvas, tint)
for pid in ("t_rear_fin", "t_front_fin", "t_shell"):
    place(canvas, Image.open(os.path.join(ROOT, TEX[pid])).convert("RGBA"),
          pid, SC, ORIGIN)

draw = ImageDraw.Draw(canvas)
# 后脚轮廓（按 alpha 找左缘）
rear = Image.new("RGBA", (W, H), (0, 0, 0, 0))
place(rear, Image.open(os.path.join(ROOT, TEX["t_rear_fin"])).convert("RGBA"),
      "t_rear_fin", SC, ORIGIN)
a = rear.split()[3]
import numpy as np
ys, xs = np.where(np.asarray(a) > 40)
draw.rectangle([xs.min(), ys.min(), xs.max(), ys.max()], outline=(0, 0, 255, 255),
               width=2)
draw.text((xs.min(), ys.min() - 12), "rear leg", fill=(0, 0, 255, 255))

# 壳轮廓
sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
place(sh, Image.open(os.path.join(ROOT, TEX["t_shell"])).convert("RGBA"),
      "t_shell", SC, ORIGIN)
ys2, xs2 = np.where(np.asarray(sh.split()[3]) > 40)
draw.rectangle([xs2.min(), ys2.min(), xs2.max(), ys2.max()],
               outline=(255, 140, 0, 255), width=2)
draw.text((xs2.min(), ys2.max() + 4), "shell", fill=(255, 140, 0, 255))

# 旋转中心 + 当前最大半径圆
tp = parts["t_tail"]
(bx, by), _ = bone_xform("t_tail")
s = float(tp["s"])
pv = (float(tp["pivot"][0]), float(tp["pivot"][1]))
bounds_r = []
for root in [(300.0, 318.0)]:
    rr = (bx + (root[0] - pv[0]) * s, by + (root[1] - pv[1]) * s)
    cx, cy = rig_to_px(rr, SC, ORIGIN)
    ta = tail.split()[3]
    ys3, xs3 = np.where(np.asarray(ta) > 40)
    d = np.hypot(xs3 - root[0], ys3 - root[1]) * s * SC
    rpx = d.max()
    draw.ellipse([cx - rpx, cy - rpx, cx + rpx, cy + rpx],
                 outline=(255, 0, 255, 255), width=2)
    draw.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=(255, 255, 0, 255))
    draw.text((cx + 8, cy), "pivot  R=%.0f" % (rpx / SC), fill=(120, 0, 120, 255))
    print("pivot rig", rr, "R rig", d.max() / SC,
          "leg left px", xs.min(), "pivot px", cx, "fan left px",
          cx - rpx, "shell left px", xs2.min())

# 骨骼实际旋转中心（pose pivot 250,315）
bb2 = (bx, by)
cx2, cy2 = rig_to_px(bb2, SC, ORIGIN)
draw.line([cx2 - 8, cy2, cx2 + 8, cy2], fill=(0, 200, 0, 255), width=2)
draw.line([cx2, cy2 - 8, cx2, cy2 + 8], fill=(0, 200, 0, 255), width=2)
draw.text((cx2 + 8, cy2 - 14), "bone(frame pivot)", fill=(0, 130, 0, 255))
print("bone rig", bb2)

canvas.convert("RGB").save(OUT)
print("saved", OUT, canvas.size, "SC", round(SC, 2))
