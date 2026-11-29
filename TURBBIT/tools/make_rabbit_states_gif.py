"""Preview the new rabbit's idle / crouch / hit states as GIFs (pose3 based).

Idle uses the producer's pose3 layout and its z (occlusion) order, rendered from
the same 396x378 layered parts the pose board uses. Crouch and hit are whole-body
drawings at the same sheet scale (0.26). Switching squeezes, then pops.
The hit state's two eyes are separate art -> they spin like dizzy cartoon eyes.
"""
import json
import math
import os

import cv2
import numpy as np
from PIL import Image

ROOT = "d:/GAMESTUDIO/TURBBIT/"
SHEET = ROOT + "art_source/sheets/"
ASSET = ROOT + "art_source/pose_board/assets/"
OUT = ROOT + "screenshots/"
PAPER = (244, 239, 228, 255)
## RS=2：整帧在 960 上渲染再降到 240，边缘不再糊（240 直接渲染等于反向放大）。
RS = 2
W = H = 480 * RS
CX, FEET = 240 * RS, 432 * RS
STATE_SCALE = 0.26 * RS
FPS = 25

POSE3 = json.loads(open(ROOT + "art_source/pose/pose3.json",
                        encoding="utf-8").read())
P3 = {p["id"]: p for p in POSE3["parts"]}
RAB_ORDER = [p["id"] for p in POSE3["parts"] if p["id"].startswith("nr_")]
# 待机不做“摇头晃脑”：只有呼吸、极轻的手臂跟随，耳朵偶尔抖一下。
Wobble = {"nr_ear_l": -1.0, "nr_ear_r": 1.0,
          "nr_arm_l": -0.4, "nr_arm_r": 0.4}


def cut(name):
    im = Image.open(SHEET + name).convert("RGBA")
    bb = im.split()[3].getbbox()
    return im, im.crop(bb), bb


def warp_about(img, pivot, angle, scale=1.0, dx=0.0, dy=0.0):
    arr = np.array(img)
    M = cv2.getRotationMatrix2D(pivot, angle, scale)
    M[0, 2] += dx
    M[1, 2] += dy
    out = cv2.warpAffine(arr, M, (img.width, img.height),
                         flags=cv2.INTER_LINEAR,
                         borderMode=cv2.BORDER_CONSTANT,
                         borderValue=(0, 0, 0, 0))
    return Image.fromarray(out, "RGBA")


# ---- idle from pose3，但直接用 sheet 原图（不经过 0.26 的摆件台贴图）----
IDLE_META = {
    "nr_head": ("兔子头部.png", (0.50, 0.96)),
    "nr_ear_l": ("兔子耳朵1.png", (0.50, 0.98)),
    "nr_ear_r": ("兔子耳朵2（右耳）.png", (0.50, 0.98)),
    "nr_torso": ("兔子躯干.png", (0.50, 0.55)),
    "nr_short": ("兔子裤衩.png", (0.50, 0.35)),
    "nr_arm_l": ("兔子左手.png", (0.50, 0.50)),
    "nr_arm_r": ("兔子右手.png", (0.50, 0.50)),
    "nr_foot_l": ("兔子左脚.png", (0.50, 0.20)),
    "nr_foot_r": ("兔子右脚.png", (0.50, 0.20)),
}
_idle = []
for pid in RAB_ORDER:
    p = P3[pid]
    fn, frac = IDLE_META[pid]
    _, crop, _ = cut(fn)
    k = 0.26 * RS * float(p["s"])
    im = crop.resize((max(1, int(crop.width * k)),
                      max(1, int(crop.height * k))), Image.LANCZOS)
    _idle.append((pid, p, frac, im, (im.width * frac[0], im.height * frac[1])))

# reference mapping: compose once, find content bbox, keep feet at FEET
def foot_anchor(fig, band=10):
    """(脚底横坐标, 最低点 y)：三个状态都用它对齐，脚不会忽高忽低。"""
    a = np.array(fig.split()[3])
    ys, xs = np.where(a > 16)
    if len(ys) == 0:
        return (W * 0.5, float(FEET))
    ymax = float(ys.max())
    sel = ys > ymax - band
    return (float(xs[sel].mean()), ymax)


_ref = Image.new("RGBA", (720 * RS, 720 * RS), (0, 0, 0, 0))
for pid, p, frac, im, pv in _idle:
    _ref.alpha_composite(im, (int(p["x"] * RS - pv[0]), int(p["y"] * RS - pv[1])))
_ax, _ay = foot_anchor(_ref, band=20)
OFF_X = CX - _ax
OFF_Y = FEET - _ay


## 循环必须是整周期，否则 GIF 每圈回跳一次，看起来就是“卡”。
## 1.6 s 一圈：呼吸/摇晃各 1 个周期；头/耳/手臂 2 个周期（有相位差，像跟随）。
LOOP = 2.0
W0 = 2.0 * math.pi / LOOP
PHASE = {"nr_ear_l": 0.55, "nr_ear_r": 1.15,
         "nr_arm_l": 0.30, "nr_arm_r": 0.50}


def render_idle(t, squash=(1.0, 1.0), lift=0.0, lean=0.0):
    stage = Image.new("RGBA", (720 * RS, 720 * RS), (0, 0, 0, 0))
    # 一圈 2.0 s 里只有一次很短的耳朵抖（不对称，只抖左耳），其余时间头不动。
    flick = -5.0 * math.exp(-((t - 1.55) / 0.055) ** 2)
    for pid, p, frac, im, pv in _idle:
        ph = PHASE.get(pid, 0.0)
        ang = p["rot"] + Wobble.get(pid, 0.0) * math.sin(W0 * t + ph)
        dy = 0.0
        if pid == "nr_head":
            ang = p["rot"]
            dy = 1.0 * RS * math.sin(W0 * t + 0.4)
        elif pid == "nr_ear_l":
            ang += flick
        moved = warp_about(im, pv, ang, 1.0, 0.0, dy)
        stage.alpha_composite(moved, (int(p["x"] * RS - pv[0]),
                                      int(p["y"] * RS - pv[1])))
    # 极轻的重心变化，绕脚底
    stage = warp_about(stage, (_ax, _ay), 0.10 * math.sin(W0 * t + 0.5))
    sy = 1.0 + 0.022 * math.sin(W0 * t) + (squash[1] - 1.0)
    sx = 1.0 - 0.010 * math.sin(W0 * t) + (squash[0] - 1.0)
    fx = _ax
    fy = _ay
    stage = warp_about(stage, (fx, fy), 0.0, 1.0)
    if abs(sx - 1.0) > 1e-4 or abs(sy - 1.0) > 1e-4:
        arr = np.array(stage)
        M = cv2.getRotationMatrix2D((fx, fy), 0.0, 1.0)
        M[0, 0] = sx
        M[1, 1] = sy
        M[0, 2] = fx - fx * sx
        M[1, 2] = fy - fy * sy
        stage = Image.fromarray(cv2.warpAffine(
            arr, M, (720 * RS, 720 * RS), flags=cv2.INTER_LINEAR,
            borderMode=cv2.BORDER_CONSTANT, borderValue=(0, 0, 0, 0)), "RGBA")
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out.alpha_composite(stage, (int(OFF_X), int(OFF_Y - lift)))
    return out


# ---- whole-body states, same sheet scale ----
_crouch_im, _crouch, _ = cut("兔子下蹲.png")
_hit_im, _hit, _hit_bb = cut("兔子撞晕-身体2.0.png")
_eye_r_im, _eye_r, _eye_r_bb = cut("兔子撞晕-放在右边的眼睛.png")
_eye_l_im, _eye_l, _eye_l_bb = cut("兔子撞晕-放在左边的眼镜2.0.png")
_fx, _effect, _ = cut("兔子撞晕-特效.png")


def _scaled(im, k):
    return im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))),
                     Image.LANCZOS)


_crouch_scaled = _scaled(_crouch, STATE_SCALE)
_cax, _cay = foot_anchor(_crouch_scaled)
_hit_scaled = _scaled(_hit, STATE_SCALE)
_hax, _hay = foot_anchor(_hit_scaled)


def render_crouch(t):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    k = 1.0 + 0.012 * math.sin(t * 2.4)
    im = _scaled(_crouch, STATE_SCALE * k)
    layer.alpha_composite(im, (int(CX - _cax * k), int(FEET - _cay * k)))
    return layer


def render_hit(t):
    g = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    body = _hit_scaled
    bx = CX - _hax
    by = FEET - _hay
    # impact spikes on the RIGHT side, behind the body
    k = min(1.0, t / 0.12)
    if k > 0.0:
        fx = _scaled(_effect, STATE_SCALE * (0.86 + 0.14 * k))
        fx = fx.rotate(8.0 * math.sin(t * 9.0), resample=Image.BICUBIC)
        alpha = int(255 * max(0.0, 1.0 - max(0.0, t - 0.9) / 0.45))
        if alpha > 0:
            a = np.array(fx)
            a[..., 3] = (a[..., 3].astype(np.float32) * (alpha / 255.0)).astype(np.uint8)
            fx = Image.fromarray(a, "RGBA")
            g.alpha_composite(fx, (int(bx + body.width * 0.52),
                                   int(by - fx.height * 0.12)))
    shake = math.sin(t * 55.0) * max(0.0, 2.2 - t * 8.0) * RS
    g.alpha_composite(body, (int(bx + shake), int(by)))
    # eyes spin in opposite directions and orbit a little.
    # 旋转前先加一圈透明边，否则转起来会把眼睛边缘裁掉。
    for eye, bb, spin in ((_eye_r, _eye_r_bb, 1.0), (_eye_l, _eye_l_bb, -1.0)):
        e = _scaled(eye, STATE_SCALE * 1.05)
        pad = int(max(e.width, e.height) * 0.6) + 4
        tile = Image.new("RGBA", (e.width + pad * 2, e.height + pad * 2),
                         (0, 0, 0, 0))
        tile.alpha_composite(e, (pad, pad))
        cx, cy = pad + e.width * 0.5, pad + e.height * 0.5
        ang = spin * t * 540.0
        ox = math.cos(spin * t * 6.0) * 2.0 * RS
        oy = math.sin(spin * t * 6.0) * 2.0 * RS
        moved = warp_about(tile, (cx, cy), ang, 1.0, ox, oy)
        x = bx + (bb[0] - _hit_bb[0]) * STATE_SCALE - pad
        y = by + (bb[1] - _hit_bb[1]) * STATE_SCALE - pad
        g.alpha_composite(moved, (int(x), int(y)))
    # 整组（身体+眼睛+火花）一起挤压回弹，中心/脚底保持不动。
    e = math.exp(-t * 8.0)
    sx = 1.0 + 0.07 * e
    sy = 1.0 - 0.06 * e
    M = cv2.getRotationMatrix2D((CX, FEET), 0.0, 1.0)
    M[0, 0] = sx
    M[1, 1] = sy
    M[0, 2] = CX - CX * sx + shake * 0.6
    M[1, 2] = FEET - FEET * sy
    return Image.fromarray(cv2.warpAffine(
        np.array(g), M, (W, H), flags=cv2.INTER_LINEAR,
        borderMode=cv2.BORDER_CONSTANT, borderValue=(0, 0, 0, 0)), "RGBA")


_breath_im, _breath, _ = cut("兔子憋气.png")
_breath_scaled = _scaled(_breath, STATE_SCALE)
_bax, _bay = foot_anchor(_breath_scaled)


def render_breath(t):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    k = 1.0 + 0.008 * math.sin(t * 7.0)
    im = _scaled(_breath, STATE_SCALE * k)
    tremble = math.sin(t * 31.0) * 0.8 * RS
    layer.alpha_composite(im, (int(CX - _bax * k + tremble),
                               int(FEET - _bay * k)))
    return layer


## 起跳：蓄力压扁 → 腾空弧线 → 落地压扁回弹，脚底回原位。
def render_jump(t):
    if t < 0.15:
        q = t / 0.15
        return render_idle(t, squash=(1.0 + 0.09 * q, 1.0 - 0.11 * q))
    if t < 0.88:
        u = (t - 0.15) / 0.73
        lift = 168.0 * math.sin(math.pi * u)
        stretch = math.sin(math.pi * u)
        lean = math.radians(-4.0 * math.sin(2.0 * math.pi * u))
        return render_idle(t, squash=(1.0 - 0.035 * stretch,
                                      1.0 + 0.055 * stretch), lift=lift, lean=lean)
    q = min(1.0, max(0.0, (t - 0.88) / 0.32))
    spring = math.exp(-6.0 * q) * math.cos(10.0 * q)
    return render_idle(t, squash=(1.0 + 0.11 * spring, 1.0 - 0.13 * spring))


def compose(fig):
    bg = Image.new("RGBA", (W, H), PAPER)
    bg.alpha_composite(fig)
    return bg.convert("RGB")


def save_gif(frames, path):
    frames[0].save(path, save_all=True, append_images=frames[1:],
                   duration=int(1000 / FPS), loop=0, optimize=True)
    print("GIF", path, len(frames), "frames")


def _sticker_frames(figs, size, margin=0.06):
    bbs = [f.split()[3].getbbox() for f in figs if f.split()[3].getbbox()]
    x0 = min(b[0] for b in bbs); y0 = min(b[1] for b in bbs)
    x1 = max(b[2] for b in bbs); y1 = max(b[3] for b in bbs)
    w, h = x1 - x0, y1 - y0
    pad = int(max(w, h) * margin) + 4
    side = max(w, h) + pad * 2
    cx = (x0 + x1) // 2
    cy = y1 - side // 2 + pad // 2
    box = (cx - side // 2, cy - side // 2, cx + side // 2, cy + side // 2)
    out = []
    for f in figs:
        crop = f.crop(box).resize((size, size), Image.LANCZOS)
        bg = Image.new("RGBA", (size, size), (255, 255, 255, 255))
        bg.alpha_composite(crop)
        out.append(bg.convert("RGB"))
    return out


def save_sticker(figs, path, size=240, margin=0.06, max_bytes=500_000):
    """WeChat sticker: 240px, tries 128→64 colors until it fits the 500KB cap."""
    frames = _sticker_frames(figs, size, margin)
    for colors in (128, 112, 96, 80, 64):
        out = [f.quantize(colors=colors, method=Image.FASTOCTREE,
                          dither=Image.NONE) for f in frames]
        out[0].save(path, save_all=True, append_images=out[1:],
                    duration=40, loop=0, optimize=True)
        if os.path.getsize(path) <= max_bytes:
            break
    print("STICKER", path, len(frames), "frames", colors, "colors",
          os.path.getsize(path), "bytes")


def save_hires(figs, path, size=400, colors=192):
    """Chat version: same crop, bigger and with more colors (not sticker-capped)."""
    frames = _sticker_frames(figs, size)
    out = [f.quantize(colors=colors, method=Image.FASTOCTREE, dither=Image.NONE)
           for f in frames]
    out[0].save(path, save_all=True, append_images=out[1:],
                duration=40, loop=0, optimize=True)
    print("HIRES", path, os.path.getsize(path), "bytes")


def seq_with_switch(target_render, seconds=2.4, pre=0.75, post=1.45):
    out = []
    for i in range(int(seconds * FPS)):
        t = i / FPS
        if t < pre:
            out.append(render_idle(t))
        elif t < pre + 0.20:
            k = (t - pre) / 0.20
            if k < 0.55:
                q = k / 0.55
                out.append(render_idle(t, squash=(1.0 + 0.16 * q, 1.0 - 0.14 * q)))
            else:
                q = (k - 0.55) / 0.45
                fig = target_render(0.0)
                s = 0.92 + 0.08 * q
                M = cv2.getRotationMatrix2D((CX, FEET), 0.0, 1.0)
                M[0, 0] = s
                M[1, 1] = s
                M[0, 2] = CX - CX * s
                M[1, 2] = FEET - FEET * s
                out.append(Image.fromarray(cv2.warpAffine(
                    np.array(fig), M, (W, H), flags=cv2.INTER_LINEAR,
                    borderMode=cv2.BORDER_CONSTANT,
                    borderValue=(0, 0, 0, 0)), "RGBA"))
        else:
            out.append(target_render(t - (pre + 0.20)))
    return out


if __name__ == "__main__":
    idle_figs = [render_idle(i / FPS) for i in range(int(LOOP * FPS))]
    crouch_figs = seq_with_switch(render_crouch)
    hit_figs = seq_with_switch(render_hit, seconds=2.1, pre=0.65, post=1.25)
    save_gif([compose(f) for f in idle_figs], OUT + "rabbit_idle.gif")
    save_gif([compose(f) for f in crouch_figs], OUT + "rabbit_crouch.gif")
    save_gif([compose(f) for f in hit_figs], OUT + "rabbit_hit.gif")
    compose(render_idle(0.5)).save(OUT + "_state_idle.png")
    compose(render_crouch(0.4)).save(OUT + "_state_crouch.png")
    compose(render_hit(0.45)).save(OUT + "_state_hit.png")
    # 起跳 / 憋气
    jump_figs = [render_jump(i / FPS) for i in range(int(1.2 * FPS))]
    breath_figs = seq_with_switch(render_breath, seconds=2.1, pre=0.6, post=1.5)
    save_gif([compose(f) for f in jump_figs], OUT + "rabbit_jump_preview.gif")
    save_gif([compose(f) for f in breath_figs], OUT + "rabbit_breath_preview.gif")
    # WeChat stickers: 240x240, subject fills the frame.
    os.makedirs(OUT + "stickers", exist_ok=True)
    save_sticker(idle_figs, OUT + "stickers/rabbit_idle_240.gif")
    save_sticker(crouch_figs, OUT + "stickers/rabbit_crouch_240.gif")
    save_sticker(hit_figs, OUT + "stickers/rabbit_hit_240.gif")
    save_sticker(jump_figs, OUT + "stickers/rabbit_jump_240.gif")
    save_sticker(breath_figs, OUT + "stickers/rabbit_breath_240.gif")
    os.makedirs(OUT + "stickers_hires", exist_ok=True)
    save_hires(idle_figs, OUT + "stickers_hires/rabbit_idle_400.gif")
    save_hires(crouch_figs, OUT + "stickers_hires/rabbit_crouch_400.gif")
    save_hires(hit_figs, OUT + "stickers_hires/rabbit_hit_400.gif")
    save_hires(jump_figs, OUT + "stickers_hires/rabbit_jump_400.gif")
    save_hires(breath_figs, OUT + "stickers_hires/rabbit_breath_400.gif")
    print("STILLS saved")
