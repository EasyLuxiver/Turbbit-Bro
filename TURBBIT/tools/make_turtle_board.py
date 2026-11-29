"""把画师新拆的乌龟部件对齐到同一张 396x378 画布，生成摆件工作台 canvas_turtle.html。

身体部件在原画里已经按位置切好；头和两张表情被放在画布另一侧，
用 alpha 模板匹配找回它们在整身图里的位置。输出对齐后的 tb_*.png。
"""
import base64
import io
import json
import os

import cv2
import numpy as np
from PIL import Image

ROOT = r"d:\GAMESTUDIO\TURBBIT"
SHEET = os.path.join(ROOT, "art_source", "sheets")
ASSETS = os.path.join(ROOT, "art_source", "pose_board", "assets")
OUT_HTML = os.path.join(ROOT, "art_source", "pose_board", "canvas_turtle.html")
CANVAS = (396, 378)

# id, 文件, 中文名, 放置方式 ("bbox" 或 ("match", 参考图区域)）
PARTS = [
    ("tb_tail", "乌龟待机-尾巴.png", "尾巴", "bbox"),
    ("tb_foot_bl", "乌龟待机-后爪左.png", "后爪·左", "bbox"),
    ("tb_foot_br", "乌龟待机-后爪右.png", "后爪·右", "bbox"),
    ("tb_foot_bm", "乌龟待机-后爪中.png", "后爪·中", "bbox"),
    ("tb_belly", "乌龟待机-肚子.png", "肚子", "bbox"),
    ("tb_shell_part", "乌龟待机-壳（部分.png", "壳·局部", "bbox"),
    ("tb_shell", "乌龟待机-壳.png", "壳", "bbox"),
    ("tb_paw_l", "乌龟待机-前爪-左.png", "前爪·左", "bbox"),
    ("tb_paw_r", "乌龟待机-前爪-右.png", "前爪·右", "bbox"),
    ("tb_paw_m", "乌龟待机-前爪-中.png", "前爪·中", "bbox"),
    ("tb_head", "乌龟待机-头.png", "头", "match"),
    ("tb_face", "乌龟待机-表情.png", "表情·待机", "match"),
    ("tb_face_hold", "乌龟憋气-表情.png", "表情·憋气", "match"),
]


def load(name):
    return Image.open(os.path.join(SHEET, name)).convert("RGBA")


def match_pos(full_alpha, part):
    bb = part.split()[3].getbbox()
    t = np.asarray(part.crop(bb))[..., 3].astype(np.float32) / 255.0
    res = cv2.matchTemplate(full_alpha, t, cv2.TM_CCORR_NORMED)
    _, mx, _, loc = cv2.minMaxLoc(res)
    return loc, float(mx), bb


def main():
    full = load("乌龟待机-完整.png")
    fa = np.asarray(full)[..., 3].astype(np.float32) / 255.0
    placed = []
    for pid, fname, label, mode in PARTS:
        im = load(fname)
        bb = im.split()[3].getbbox()
        if mode == "match":
            # 表情只在头部区域里匹配：整图里白色区域太多，会误配到壳上。
            if "表情" in fname:
                hx0, hy0, hx1, hy1 = 2500, 620, 3200, 1100
                fa_sub = fa[hy0:hy1, hx0:hx1]
                bb2 = im.split()[3].getbbox()
                t = np.asarray(im.crop(bb2))[..., 3].astype(np.float32) / 255.0
                res = cv2.matchTemplate(fa_sub, t, cv2.TM_CCORR_NORMED)
                _, score, _, loc = cv2.minMaxLoc(res)
                pos = (hx0 + loc[0], hy0 + loc[1])
            else:
                (mx, my), score, _ = match_pos(fa, im)
                pos = (mx, my)
            print(pid, "match", pos, "score", round(score, 3))
        else:
            pos = (bb[0], bb[1])
        placed.append((pid, fname, label, im.crop(bb), pos, bb))
    # 统一装配框
    xs0 = min(p[4][0] for p in placed)
    ys0 = min(p[4][1] for p in placed)
    xs1 = max(p[4][0] + p[3].width for p in placed)
    ys1 = max(p[4][1] + p[3].height for p in placed)
    print("assembly", (xs0, ys0, xs1, ys1))
    k = min(CANVAS[0] / float(xs1 - xs0), CANVAS[1] / float(ys1 - ys0))
    offx = 0.0
    offy = (CANVAS[1] - (ys1 - ys0) * k) * 0.5

    assets = {}
    entries = []
    for pid, fname, label, crop, pos, bb in placed:
        im = crop.resize((max(1, int(round(crop.width * k))),
                          max(1, int(round(crop.height * k)))), Image.LANCZOS)
        canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        canvas.alpha_composite(im, (int(round((pos[0] - xs0) * k + offx)),
                                    int(round((pos[1] - ys0) * k + offy))))
        dst = os.path.join(ASSETS, pid + ".png")
        canvas.save(dst)
        buf = io.BytesIO()
        canvas.save(buf, format="WEBP", lossless=True, quality=100)
        assets[pid] = "data:image/webp;base64," + base64.b64encode(
            buf.getvalue()).decode("ascii")
        entries.append({"id": pid, "name": label, "group": "乌龟",
                        "px": CANVAS[0] // 2, "py": CANVAS[1] // 2,
                        "x": 360, "y": 360, "rot": 0, "s": 1,
                        "flip": False, "visible": True})
    html = open(os.path.join(ROOT, "art_source", "pose_board", "canvas.html"),
                encoding="utf-8").read()
    a0 = html.find("const ASSETS = {")
    a1 = html.find("};", a0) + 2
    i0 = html.find("const INIT")
    i1 = html.find("];", i0) + 2
    new_a = "const ASSETS = " + json.dumps(assets, ensure_ascii=False) + ";"
    new_i = "const INIT   = " + json.dumps(entries, ensure_ascii=False) + ";"
    html = html[:a0] + new_a + html[a1:i0] + new_i + html[i1:]
    open(OUT_HTML, "w", encoding="utf-8").write(html)
    print("saved", OUT_HTML, len(html))


if __name__ == "__main__":
    main()
