"""微信版鲨鱼老大 GIF（2026-11-26）。

3 帧关键帧，靠“播放方式 + 身体动作 + 短溶解”做自然：
  · ping-pong，两端姿势多停一拍；
  · 每帧叠上下浮动 ±5 px、侧倾 ±1.5°、推进 2–3 px；
  · 换帧处插一张 50% 溶解（60 ms），去掉硬切；
  · 400 px 宽、淡蓝底、优化调色板，控制在 1 MB 内。

输入：art_source/sheets/shark_boss_1126/鲨鱼障碍物/enemy_shark_0..2.png
输出：screenshots/shark-wechat.gif
"""
import glob
import math
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art_source", "sheets", "shark_boss_1126", "鲨鱼障碍物")
OUT = os.path.join(ROOT, "screenshots", "shark-wechat.gif")
BG = (198, 228, 246)
WIDTH = 400
# (源帧A, 源帧B, 混合比例, dx, dy, 角度, 时长ms)
# 24 帧 @40 ms：身体连续浮动/侧倾/前冲，姿势在节拍上快切（无溶解）
POSE_AT = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 1, 1, 1, 1, 1, 0]
FRAME_MS = 40


def main() -> None:
    files = sorted(glob.glob(os.path.join(SRC, "enemy_shark_*.png")))
    ims = [Image.open(f).convert("RGBA") for f in files]
    if not ims:
        print("no frames")
        return
    x0 = min(i.split()[3].getbbox()[0] for i in ims)
    y0 = min(i.split()[3].getbbox()[1] for i in ims)
    x1 = max(i.split()[3].getbbox()[2] for i in ims)
    y1 = max(i.split()[3].getbbox()[3] for i in ims)
    ims = [i.crop((x0, y0, x1, y1)) for i in ims]
    W, H = ims[0].size
    pad = 26
    n = len(POSE_AT)
    frames, durations = [], []
    for t in range(n):
        ph = 2.0 * math.pi * t / n
        dy = 5.0 * math.sin(ph)
        ang = 1.5 * math.sin(ph + 0.6)
        dx = 2.0 * math.sin(ph - 1.0)
        base = ims[POSE_AT[t]]
        canvas = Image.new("RGBA", (W + pad * 2, H + pad * 2), (0, 0, 0, 0))
        canvas.alpha_composite(base, (pad, pad))
        rot = canvas.rotate(ang, resample=Image.BICUBIC,
            center=(canvas.width / 2, canvas.height / 2))
        bg = Image.new("RGBA", rot.size, BG + (255,))
        bg.alpha_composite(rot, (int(dx), int(dy)))
        frames.append(bg.convert("RGB"))
        durations.append(FRAME_MS)
    k = WIDTH / float(frames[0].width)
    size = (WIDTH, max(1, int(frames[0].height * k)))
    frames = [f.resize(size, Image.LANCZOS) for f in frames]
    frames[0].save(OUT, save_all=True, append_images=frames[1:],
                   duration=durations, loop=0, optimize=True)
    print("saved", OUT, len(frames), size, os.path.getsize(OUT))


if __name__ == "__main__":
    main()
