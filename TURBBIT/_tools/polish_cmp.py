# -*- coding: utf-8 -*-
from PIL import Image, ImageDraw

SRC = r"D:\GAMESTUDIO\TURBBIT\screenshots\polish"
OUT = SRC

def load(m):
    return Image.open(f"{SRC}\\z3_{m}.png").convert("RGB")

def half(im, w=780):
    h = int(im.size[1] * w / im.size[0])
    return im.resize((w, h), Image.LANCZOS)

def zoom(im, box, w=780):
    c = im.crop(box)
    h = int(c.size[1] * w / c.size[0])
    return c.resize((w, h), Image.LANCZOS)

def build(tag, mask, box, titles, note):
    base = load(0)
    after = load(mask)
    w, h = 780, 439
    c = Image.new("RGB", (w * 2 + 12, h * 2 + 12 + 26), (14, 18, 24))
    c.paste(half(base, w), (0, 26))
    c.paste(half(after, w), (w + 12, 26))
    c.paste(zoom(base, box, w), (0, 26 + h + 12))
    c.paste(zoom(after, box, w), (w + 12, 26 + h + 12))
    d = ImageDraw.Draw(c)
    d.text((8, 8), titles[0], fill=(255, 235, 150))
    d.text((w + 20, 8), titles[1], fill=(150, 245, 210))
    d.text((8, h + 34), note, fill=(190, 190, 200))
    p = f"{OUT}\\cmp_{tag}.png"
    c.save(p)
    print("saved", p, c.size)

build("1_actor", 1, (380, 320, 780, 600),
      ("BASELINE", "POLISH-1: actor ambient"),
      "upper = full frame, lower = 2x crop on the rider (warmer skin + shell in Z3)")
build("2_sun", 2, (1000, 120, 1500, 430),
      ("BASELINE", "POLISH-2: sun glow + glints"),
      "upper = full frame, lower = 2x crop on the sun / horizon")
build("3_fog", 4, (0, 240, 800, 520),
      ("BASELINE", "POLISH-4: air haze + cloud drift"),
      "upper = full frame, lower = 2x crop on far reef + horizon haze")
build("4_shadow", 8, (400, 430, 800, 640),
      ("BASELINE", "POLISH-8: shadow follows zone light"),
      "upper = full frame, lower = 2x crop under the turtle")
build("5_grade", 16, (0, 560, 420, 900),
      ("BASELINE", "POLISH-16: vignette + grain"),
      "upper = full frame, lower = 2x crop on bottom-left corner")
build("6_all", 31, (380, 300, 820, 640),
      ("BASELINE", "ALL FIVE ON"),
      "upper = full frame, lower = 2x crop on the rider")
print("done")
