"""检查尾巴扇面有没有越过后脚（2026-11-26，只读）。

把壳/后脚/前脚按 pose 叠成“身体”遮罩，再叠尾巴帧，统计扇面里
落在身体轮廓之外、而且处在后脚那一带（或更低）的像素——那些就是
“超出后腿”的部分。

用法：
    python tools/tail_leg_check.py <frames_dir> <root_x_canvas> <root_y_canvas>
"""
import glob
import json
import math
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POSE = os.path.join(ROOT, "art_source", "pose", "pose4.json")
TEX = {
    "t_shell": "art_source/turtle/龟壳.png",
    "t_rear_fin": "art_source/turtle/后脚.png",
    "t_front_fin": "art_source/turtle/前脚.png",
}
FRAMES = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "screenshots/_tail_cand")
RX = float(sys.argv[2]) if len(sys.argv) > 2 else 300.0
RY = float(sys.argv[3]) if len(sys.argv) > 3 else 318.0

parts = {p["id"]: p for p in json.load(open(POSE, encoding="utf-8"))["parts"]}
X0, Y0 = 60, 380          # rig 空间取样窗口
W, H = 520, 300

def xform(pid):
    if pid == "t_shell":
        p = parts[pid]
        return (float(p["x"]), float(p["y"])), -float(p["rot"])
    pp = parts["t_shell"]
    cp = parts[pid]
    rel = (float(cp["x"]) - float(pp["x"]), float(cp["y"]) - float(pp["y"]))
    return (float(pp["x"]) + rel[0], float(pp["y"]) + rel[1]), -float(cp["rot"])


def mask_of(img, pid, root_override=None):
    return np.asarray(mask_img(img, pid, root_override).split()[3]) > 40


def mask_img(img, pid, root_override=None):
    coeffs = _affine(pid, root_override)
    return img.transform((W, H), Image.AFFINE, coeffs, resample=Image.NEAREST)


def _affine(pid, root_override=None):
    p = parts[pid]
    (bx, by), rot = xform(pid)
    s = float(p["s"])
    pv = (float(p["pivot"][0]), float(p["pivot"][1]))
    if root_override is not None:
        shift = (root_override[0] - pv[0], root_override[1] - pv[1])
        bx += shift[0] * s
        by += shift[1] * s
        pv = root_override
    a = math.radians(rot)
    ca, sa = math.cos(a), math.sin(a)

    def inv(px, py):
        rx = px + X0 - bx
        ry = py + Y0 - by
        dx = rx * ca + ry * sa
        dy = -rx * sa + ry * ca
        return pv[0] + dx / s, pv[1] + dy / s

    o = inv(0, 0)
    ox = inv(1, 0)
    oy = inv(0, 1)
    return (ox[0] - o[0], oy[0] - o[0], o[0],
            ox[1] - o[1], oy[1] - o[1], o[1])


body = np.zeros((H, W), bool)
for pid in TEX:
    body |= mask_of(Image.open(os.path.join(ROOT, TEX[pid])).convert("RGBA"), pid)

rear = mask_of(Image.open(os.path.join(ROOT, TEX["t_rear_fin"])).convert("RGBA"),
               "t_rear_fin")
ry_ = np.where(rear.any(axis=1))[0]
rear_top = ry_.min() if len(ry_) else H
print("rear-leg rows (rig y)", rear_top + Y0, (ry_.max() + Y0) if len(ry_) else 0)

for p in sorted(glob.glob(os.path.join(FRAMES, "tail_rot_*.png"))):
    m = mask_of(Image.open(p).convert("RGBA"), "t_tail", (RX, RY))
    vis = m & ~body
    ys, xs = np.where(vis)
    if len(xs) == 0:
        print(os.path.basename(p), "no visible px")
        continue
    # 落在后脚那一带或更低、且不在身体轮廓里的像素
    band = vis.copy()
    band[:rear_top, :] = False
    by_, bx_ = np.where(band)
    print("%s visible=%d  in-leg-band=%d  minX=%d  (rig x %.1f)"
          % (os.path.basename(p), vis.sum(), band.sum(),
             (bx_.min() + X0) if len(bx_) else -1, (bx_.min() + X0) if len(bx_) else -1))
    if p.endswith("_04.png"):
        # 诊断图：身体正常色叠出来，扇面半透明，越出身体的部分染亮红
        base = Image.new("RGBA", (W, H), (198, 228, 246, 255))
        for pid in TEX:
            base.alpha_composite(mask_img(Image.open(os.path.join(ROOT, TEX[pid])).convert("RGBA"), pid))
        tint = np.zeros((H, W, 4), np.uint8)
        tint[..., 0] = 255
        tint[..., 3] = np.where(m, 90, 0)
        base = Image.alpha_composite(base, Image.fromarray(tint))
        red = np.zeros((H, W, 4), np.uint8)
        red[..., 0] = 255
        red[..., 3] = np.where(vis, 235, 0)
        base = Image.alpha_composite(base, Image.fromarray(red))
        base = base.resize((W * 2, H * 2), Image.LANCZOS)
        base.convert("RGB").save(os.path.join(ROOT, "screenshots/_diag_overrun.png"))
        print("saved screenshots/_diag_overrun.png  visible y %.0f..%.0f x %.1f..%.1f"
              % (ys.min() + Y0, ys.max() + Y0, xs.min() + X0, xs.max() + X0))
