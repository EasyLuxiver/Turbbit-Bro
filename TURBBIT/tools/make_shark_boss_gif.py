"""鲨鱼老大待机 GIF（制作人 2026-11-26，3 帧直接 ping-pong，不做光流补帧）。

光流中间帧在大鲨鱼上把墨线推歪了（制作者：崩得很厉害），所以退回原始 3 帧：
  0 → 1 → 2 单向循环，按“慢待机”给不均匀时长：0.50 / 0.35 / 0.50 s，
  一轮约 1.35 秒；不做 ping-pong（来回摆会显得抽）。

输入：art_source/sheets/shark_boss_1126/鲨鱼障碍物/enemy_shark_0..2.png
输出：screenshots/shark-boss-preview.gif（宽 460）
"""
import glob
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art_source", "sheets", "shark_boss_1126", "鲨鱼障碍物")
OUT = os.path.join(ROOT, "screenshots", "shark-boss-preview.gif")
BG = (198, 228, 246)
WIDTH = 460
FPS = 10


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
    order = list(range(len(ims)))
    durations = [500, 350, 500][:len(order)]
    frames = []
    for idx in order:
        im = ims[idx].crop((x0, y0, x1, y1))
        bg = Image.new("RGBA", im.size, BG + (255,))
        bg.alpha_composite(im)
        frames.append(bg.convert("RGB"))
    k = WIDTH / float(frames[0].width)
    size = (WIDTH, max(1, int(frames[0].height * k)))
    frames = [f.resize(size, Image.LANCZOS) for f in frames]
    frames[0].save(OUT, save_all=True, append_images=frames[1:],
                   duration=durations, loop=0, optimize=True)
    print("saved", OUT, len(frames), size)


if __name__ == "__main__":
    main()
