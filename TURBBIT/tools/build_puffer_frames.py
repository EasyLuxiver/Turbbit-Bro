"""Bake runtime puffer frames: 3x display size + a thicker dark outline.

Why: the source art is 1168 px wide and gets drawn at ~90 px. The 4 px source
outline averages away, leaving a pale blob ("发灰"). Baking at 264 px with a
6 px (2 px on screen) brown outline restores the cartoon contour.

The canvas proportions are preserved so race.gd's body-fraction math still
holds (PUFFER_BODY_BOTTOM_FRAC etc.).
"""
from PIL import Image, ImageFilter, ImageEnhance

SRC = r"d:\GAMESTUDIO\TURBBIT\art_source\scene\generated"
OUT = r"d:\GAMESTUDIO\TURBBIT\assets\art"
FRAMES = ["puffer_anim_01", "puffer_anim_02", "puffer_anim_03", "puffer_anim_04"]
TARGET_H = 320
OUTLINE_PX = 3  # at 320 px canvas -> ~1 px on screen
OUTLINE_RGB = (42, 26, 18)


def bake(name: str) -> None:
    im = Image.open(f"{SRC}\\{name}.png").convert("RGBA")
    f = TARGET_H / im.height
    im = im.resize((round(im.width * f), TARGET_H), Image.LANCZOS)
    # 源画偏奶油、缩到游戏尺寸后显灰；提饱和/对比，保持原画但不再发灰。
    rgb = ImageEnhance.Color(im.convert("RGB")).enhance(1.75)
    rgb = ImageEnhance.Contrast(rgb).enhance(1.1)
    rgb = ImageEnhance.Brightness(rgb).enhance(1.04)
    a = im.split()[3]
    im = rgb.convert("RGBA")
    im.putalpha(a)
    alpha = im.split()[3]
    grow = alpha.filter(ImageFilter.MaxFilter(OUTLINE_PX * 2 + 1))
    dark = Image.new("RGBA", im.size, OUTLINE_RGB + (0,))
    dark.putalpha(grow)
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.alpha_composite(dark)
    out.alpha_composite(im)
    dst = f"{OUT}\\{name}_runtime.png"
    out.save(dst)
    print("baked", dst, out.size)


def main() -> None:
    for n in FRAMES:
        bake(n)


if __name__ == "__main__":
    main()
