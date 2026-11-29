"""巫师飞行 GIF（制作人 2026-11-26 给的 8 帧）。

输入：art_source/sheets/wizard_1126/巫师_0000..0007.png（614x366，透明底）
输出：screenshots/wizard-preview.gif（宽 420，10 fps 循环）
背景用游戏天空色，避免 GIF 1-bit 透明把边缘啃出锯齿。
"""
import glob
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art_source", "sheets", "wizard_1126")
OUT = os.path.join(ROOT, "screenshots", "wizard-preview.gif")
SKY = (198, 228, 246)
WIDTH = 420
FPS = 10


def main() -> None:
    files = sorted(glob.glob(os.path.join(SRC, "巫师_*.png")))
    if not files:
        print("no frames")
        return
    frames = []
    for f in files:
        im = Image.open(f).convert("RGBA")
        bg = Image.new("RGBA", im.size, SKY + (255,))
        bg.alpha_composite(im)
        frames.append(bg.convert("RGB"))
    k = WIDTH / float(frames[0].width)
    size = (WIDTH, max(1, int(frames[0].height * k)))
    frames = [f.resize(size, Image.LANCZOS) for f in frames]
    frames[0].save(OUT, save_all=True, append_images=frames[1:],
                   duration=int(1000 / FPS), loop=0, optimize=True)
    print("saved", OUT, len(frames), size)


if __name__ == "__main__":
    main()
