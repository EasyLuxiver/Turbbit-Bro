"""乌龟尾巴转动的演示 GIF（制作人 2026-11-26）。

用现成的龟壳当“身体”，把 6 张尾巴帧接在壳的尾端，ping-pong 转一圈，
让制作人看清尾巴是怎么转的。只做演示，不改游戏资源。

输入：
  art_source/turtle/龟壳.png（396x378，壳在 (13,279)-(169,364)）
  art_source/sheets/tail_1126/尾巴_0000..0005.png（4041x2191，同一画布）
输出：screenshots/tail-rotate-preview.gif（12 fps，ping-pong）
"""
import glob
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TAIL_DIR = os.path.join(ROOT, "art_source", "sheets", "tail_1126")
SHELL = os.path.join(ROOT, "art_source", "turtle", "龟壳.png")
OUT = os.path.join(ROOT, "screenshots", "tail-rotate-preview.gif")
BG = (198, 228, 246)
FPS = 12
# 6 帧共同的取景（保住转动轴）：画布里尾巴大致在 2166..2320 / 771..1005
TAIL_BOX = (2080, 700, 2360, 1060)


def main() -> None:
    shell = Image.open(SHELL).convert("RGBA").crop((13, 279, 169, 364))
    shell = shell.resize((shell.width * 3, shell.height * 3), Image.LANCZOS)
    files = sorted(glob.glob(os.path.join(TAIL_DIR, "尾巴_*.png")))
    if not files:
        print("no tail frames")
        return
    tails = []
    for f in files:
        im = Image.open(f).convert("RGBA").crop(TAIL_BOX)
        k = 0.9
        im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)
        tails.append(im)
    frames = []
    order = list(range(len(tails))) + list(range(len(tails) - 2, 0, -1))
    for idx in order:
        canvas = Image.new("RGBA", (720, 420), BG + (255,))
        canvas.alpha_composite(shell, (230, 110))
        # 尾巴根部（取景框里的 (240,170)）对准壳的左下角
        root = (240 * 0.9, 170 * 0.9)
        canvas.alpha_composite(tails[idx], (int(272 - root[0]), int(258 - root[1])))
        frames.append(canvas.convert("RGB"))
    frames[0].save(OUT, save_all=True, append_images=frames[1:],
                   duration=int(1000 / FPS), loop=0, optimize=True)
    print("saved", OUT, len(frames), frames[0].size)


if __name__ == "__main__":
    main()
