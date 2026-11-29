"""乌龟游泳（局部动画）：前爪、后爪各画 5 拍，按制作人给的顺序轮流。

顺序：前爪 中→左→中→右→中，然后后爪 左→中→右→中→左。
前爪序列播放时后爪停在「左」，后爪序列播放时前爪停在「中」。
所有爪子共用同一个关节锚点（前爪用 paw_m 的位置，后爪用 foot_bl 的位置）。
"""
import json
import math
import os

from PIL import Image, ImageDraw

ROOT = r"d:\GAMESTUDIO\TURBBIT"
POSE = os.path.join(ROOT, "art_source", "pose_board", "pose_turtle.json")
ASSETS = os.path.join(ROOT, "art_source", "pose_board", "assets")
OUT = os.path.join(ROOT, "screenshots")
W, H = 520, 400
SCALE = 0.62
BASE = {"tb_shell", "tb_shell_part", "tb_belly", "tb_tail", "tb_head", "tb_face"}
FRONT = ["tb_paw_m", "tb_paw_l", "tb_paw_m", "tb_paw_r", "tb_paw_m"]
REAR = ["tb_foot_bl", "tb_foot_bm", "tb_foot_br", "tb_foot_bm", "tb_foot_bl"]


def water(w, h, top):
    im = Image.new("RGB", (w, h))
    dr = ImageDraw.Draw(im)
    for y in range(h):
        if y < top:
            f = y / float(top)
            dr.rectangle([0, y, w, y + 1],
                         fill=(int(130 + 60 * f), int(200 + 30 * f), 235))
        else:
            f = (y - top) / float(h - top)
            dr.rectangle([0, y, w, y + 1],
                         fill=(int(28 + 30 * f), int(96 + 40 * f), int(140 + 40 * f)))
    return im


def main():
    pose = json.loads(open(POSE, "rb").read().decode("utf-8"))
    by_id = {p["id"]: p for p in pose["parts"]}
    order = [p["id"] for p in pose["parts"]]

    def render(front_id, rear_id, bob, tilt):
        canvas = Image.new("RGBA", (720, 720), (0, 0, 0, 0))
        for pid in order:
            draw_id = pid
            if pid == "tb_paw_m":
                draw_id = front_id
            elif pid == "tb_foot_bl":
                draw_id = rear_id
            if pid not in BASE and pid not in ("tb_paw_m", "tb_foot_bl"):
                continue
            p = by_id[pid]
            im = Image.open(os.path.join(ASSETS, draw_id + ".png")).convert("RGBA")
            px, py = p["pivot"]
            s = p["s"]
            im = im.resize((max(1, int(round(im.width * s))),
                            max(1, int(round(im.height * s)))), Image.LANCZOS)
            px *= s
            py *= s
            if abs(p["rot"]) > 0.01:
                im = im.rotate(p["rot"], resample=Image.BICUBIC,
                               center=(px, py), expand=False)
            canvas.alpha_composite(im, (int(round(p["x"] - px)),
                                        int(round(p["y"] - py))))
        if abs(tilt) > 0.01:
            canvas = canvas.rotate(tilt, resample=Image.BICUBIC,
                                   center=(360, 360), expand=False)
        return canvas

    beats = []
    for i in range(5):
        beats.append((FRONT[i], "tb_foot_bl"))
    for i in range(5):
        beats.append(("tb_paw_m", REAR[i]))
    frames = []
    for i, (f, r) in enumerate(beats):
        ph = i / float(len(beats)) * math.tau
        canvas = render(f, r, 0.0, math.sin(ph) * 1.0)
        sm = canvas.resize((int(720 * SCALE), int(720 * SCALE)), Image.LANCZOS)
        bg = water(W, H, int(H * 0.30)).convert("RGBA")
        bg.alpha_composite(sm, ((W - sm.width) // 2,
                                int(H * 0.5 - sm.height * 0.5
                                    + math.sin(ph) * 2.0)))
        frames.append(bg.convert("RGB"))
    frames[0].save(os.path.join(OUT, "turtle-swim.gif"), save_all=True,
                   append_images=frames[1:], duration=120, loop=0, optimize=True)
    frames[0].save(os.path.join(OUT, "turtle-swim-wechat.gif"), save_all=True,
                   append_images=frames[1:], duration=100, loop=0, optimize=True)
    print("saved", len(frames), "frames")


if __name__ == "__main__":
    main()
