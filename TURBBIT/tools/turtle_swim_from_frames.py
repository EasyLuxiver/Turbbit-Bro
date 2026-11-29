"""Compose the turtle swim sticker from transparent rig frames (+ motion arcs)."""
import glob
import math
import os

from PIL import Image, ImageDraw

ROOT = "d:/GAMESTUDIO/TURBBIT/"
FRAMES = ROOT + "screenshots/turtle_swim_frames/"
OUT = ROOT + "screenshots/"
LOOP = 1.2
FPS = 25


def main():
    fs = sorted(glob.glob(FRAMES + "tswim_*.png"))
    if not fs:
        raise SystemExit("no frames")
    ims = [Image.open(f).convert("RGBA") for f in fs]
    bbs = [im.split()[3].getbbox() for im in ims]
    x0 = min(b[0] for b in bbs); y0 = min(b[1] for b in bbs)
    x1 = max(b[2] for b in bbs); y1 = max(b[3] for b in bbs)
    w, h = x1 - x0, y1 - y0
    pad = int(max(w, h) * 0.06) + 4
    side = max(w, h) + pad * 2
    cx = (x0 + x1) // 2
    cy = y1 - side // 2 + pad // 2
    box = (cx - side // 2, cy - side // 2, cx + side // 2, cy + side // 2)
    fin = None
    try:
        import json
        fin = json.load(open(ROOT + "screenshots/turtle_swim_fin.json"))
    except Exception:
        fin = None
    out = []
    for i, im in enumerate(ims):
        crop = im.crop(box)
        bg = Image.new("RGBA", crop.size, (255, 255, 255, 255))
        bg.alpha_composite(crop)
        # 辅助线已去掉。
        out.append(bg.convert("RGB").resize((240, 240), Image.LANCZOS)
                   .quantize(colors=128, method=Image.FASTOCTREE,
                             dither=Image.NONE))
    os.makedirs(OUT + "stickers", exist_ok=True)
    out[0].save(OUT + "stickers/turtle_swim_240.gif", save_all=True,
                append_images=out[1:], duration=40, loop=0, optimize=True)
    print("STICKER", OUT + "stickers/turtle_swim_240.gif", len(out),
          os.path.getsize(OUT + "stickers/turtle_swim_240.gif"))
    # 400 hires (no palette cap)
    hi = []
    for i, im in enumerate(ims):
        crop = im.crop(box)
        bg = Image.new("RGBA", crop.size, (255, 255, 255, 255))
        bg.alpha_composite(crop)
        hi.append(bg.convert("RGB").resize((400, 400), Image.LANCZOS)
                  .quantize(colors=192, method=Image.FASTOCTREE, dither=Image.NONE))
    hi[0].save(OUT + "stickers_hires/turtle_swim_400.gif", save_all=True,
               append_images=hi[1:], duration=40, loop=0, optimize=True)
    print("HIRES", os.path.getsize(OUT + "stickers_hires/turtle_swim_400.gif"))


if __name__ == "__main__":
    main()
