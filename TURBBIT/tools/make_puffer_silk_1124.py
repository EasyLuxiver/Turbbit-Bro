"""11.24 河豚鼓气动画（第三包 puffer1124c）：六张原姿势 + 缩放补帧 + 弹跳时间曲线。

旧版丝滑帧（puffer_silk_00..11）实测：173→245 顶点→回落 220，即“一下胀到过冲、
再回落约 10%”。新版六张姿势 552→671（1.22 倍），做法：
  1) 起点缩到 0.92 并压扁做预备；
  2) 每两张姿势之间插两张“上一张按目标高度等比放大”的帧 —— 试过按轮廓径向变形，
     河豚右下的鳍在两张姿势间角度差很大，变形帧会把鳍拉糊/扭一下（抽搐感），
     等比放大则轮廓干净，加速时间曲线负责“砰”；
  3) 时间曲线：预备 160ms → 加速胀（34→20ms 递减）→ 过冲 1.08 → 1.03 →
     回弹 0.98/1.01（带一点横向挤压）→ 停 1s。
输出 screenshots/puffer-1124-bg.gif / puffer-1124.gif（520x520，水线 430）。
"""
import os
from PIL import Image, ImageDraw

ROOT = r"d:\GAMESTUDIO\TURBBIT"
SRC = os.path.join(ROOT, "art_source", "_incoming", "puffer1124c")
OUT = os.path.join(ROOT, "screenshots")
POSES = ["obst_puffer1.png", "obst_puffer2.png", "obst_puffer3.png",
         "obst_puffer4.png", "obst_puffer4.5.png", "obst_puffer5.png"]
# 1168 画布下的相对高度（3/4.5 是 1552 画布，已换算），强制单调。
RAW_H = [552, 561, 790 * 1168.0 / 1552.0, 592, 868 * 1168.0 / 1552.0, 671]
TARGET_H = []
_lo = 0.0
for _h in RAW_H:
    _lo = max(_lo + 6.0, _h)
    TARGET_H.append(_lo)

WORK_W, WORK_H, WORK_BASE = 1000, 900, 827
SCALE = 520.0 / WORK_W


def load_pose(name, height, sx=1.0, sy=1.0):
    im = Image.open(os.path.join(SRC, name)).convert("RGBA")
    im = im.crop(im.split()[3].getbbox())
    k = height / float(im.height)
    im = im.resize((max(1, round(im.width * k)), int(round(height))), Image.LANCZOS)
    if (sx, sy) != (1.0, 1.0):
        im = im.resize((max(1, round(im.width * sx)),
                        max(1, round(im.height * sy))), Image.LANCZOS)
    out = Image.new("RGBA", (WORK_W, WORK_H), (0, 0, 0, 0))
    out.alpha_composite(im, (WORK_W // 2 - im.width // 2, WORK_BASE - im.height))
    return out


def down(im):
    return im.resize((int(round(WORK_W * SCALE)), int(round(WORK_H * SCALE))), Image.LANCZOS)


def main():
    h0 = TARGET_H[0]
    small_h = h0 * 0.92
    seq = [load_pose(POSES[0], small_h, 1.05, 0.93),   # 预备：压扁
           load_pose(POSES[0], small_h)]               # 弹回
    ms = [30, 20]
    grow_ms = [20] * 14

    for i in range(len(POSES) - 1):
        if i == 0:
            src, ha = POSES[0], small_h
        else:
            src, ha = POSES[i], TARGET_H[i]
        hb = TARGET_H[i + 1]
        for t in (1.0 / 3.0, 2.0 / 3.0):
            seq.append(load_pose(src, ha + (hb - ha) * t))
            ms.append(grow_ms.pop(0))
        seq.append(load_pose(POSES[i + 1], hb))
        ms.append(grow_ms.pop(0) if grow_ms else 20)
    assert not grow_ms, grow_ms

    h5 = TARGET_H[-1]
    p5 = POSES[-1]
    # 过冲 → 回弹：统一放大后带一点横向挤压，读起来是果冻而不是单纯缩放。
    seq += [load_pose(p5, h5 * 1.045),
            load_pose(p5, h5 * 1.02),
            load_pose(p5, h5 * 0.99, 1.01),
            load_pose(p5, h5 * 1.005, 0.997),
            load_pose(p5, h5)]
    ms += [30, 20, 30, 30, 700]
    assert len(seq) == len(ms), (len(seq), len(ms))

    W = int(round(WORK_W * SCALE))
    H = int(round(WORK_H * SCALE))
    BASE = int(round(WORK_BASE * SCALE))
    figs, trans = [], []
    for im in seq:
        sm = down(im)
        bg = Image.new("RGB", (W, H))
        dr = ImageDraw.Draw(bg)
        for yy in range(0, BASE):
            f = yy / float(BASE)
            dr.rectangle([0, yy, W, yy + 1],
                         fill=(int(120 + 90 * f), int(190 + 40 * f), int(225 + 20 * f)))
        dr.rectangle([0, BASE, W, H], fill=(28, 96, 140))
        dr.rectangle([0, BASE - 2, W, BASE + 2], fill=(240, 250, 255))
        bg = bg.convert("RGBA")
        bg.alpha_composite(sm, (0, 0))
        figs.append(bg.convert("RGB"))
        tr = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        tr.alpha_composite(sm, (0, 0))
        trans.append(tr)

    figs[0].save(os.path.join(OUT, "puffer-1124-bg.gif"), save_all=True,
                 append_images=figs[1:], duration=ms, loop=0, optimize=True)
    pals = [t.quantize(colors=128, method=Image.FASTOCTREE, dither=Image.NONE) for t in trans]
    pals[0].save(os.path.join(OUT, "puffer-1124.gif"), save_all=True,
                 append_images=pals[1:], duration=ms, loop=0, optimize=True,
                 transparency=0, disposal=2)
    print("frames", len(seq), "total_ms", sum(ms))


if __name__ == "__main__":
    main()
