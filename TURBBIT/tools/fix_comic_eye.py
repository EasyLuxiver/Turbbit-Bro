"""连环画第一张：把兔子两只眼睛的墨点加粗（只改眼睛，其余像素保持原样）。

做法：在眼睛附近取墨迹掩码（灰度<110），限制在半径 14 px 内，向外膨胀 3 px，
用柔边合成纯黑（原画墨色为 (0,0,0)）。原 JPG 不动，输出无损 PNG。
输出：art_source/scene/generated/comic_stage.png
"""
import cv2
import numpy as np
from PIL import Image

SRC = r"d:\GAMESTUDIO\TURBBIT\art_source\scene\generated\comic_stage.jpg"
DST = r"d:\GAMESTUDIO\TURBBIT\art_source\scene\generated\comic_stage.png"
EYES = [(542, 325), (648, 317)]
R_CORE = 14.0
R_FADE = 20.0
DILATE_PX = 4


def ink_stats(gray, cx: int, cy: int) -> tuple:
    sub = gray[cy - 18:cy + 18, cx - 18:cx + 18]
    yy, xx = np.mgrid[0:sub.shape[0], 0:sub.shape[1]]
    disc = np.sqrt((xx - 18) ** 2 + (yy - 18) ** 2) <= 16.0
    m = (sub < 110) & disc
    if not m.any():
        return (0, 0, 0)
    ys, xs = np.nonzero(m)
    return (int(m.sum()), int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1))


def main() -> None:
    rgb = np.asarray(Image.open(SRC).convert("RGB"))
    gray = cv2.cvtColor(rgb, cv2.COLOR_RGB2GRAY)
    out = rgb.copy()
    for cx, cy in EYES:
        x0, y0 = cx - 24, cy - 24
        sub = out[y0:cy + 24, x0:cx + 24]
        g = gray[y0:cy + 24, x0:cx + 24]
        yy, xx = np.mgrid[0:sub.shape[0], 0:sub.shape[1]]
        r = np.sqrt((xx - 24.0) ** 2 + (yy - 24.0) ** 2)
        m = ((g < 110) & (r <= R_CORE)).astype(np.uint8)
        k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (DILATE_PX * 2 + 1,) * 2)
        d = cv2.dilate(m, k).astype(np.float32)
        d = cv2.GaussianBlur(d, (0, 0), 1.1)
        fade = np.clip((R_FADE - r) / (R_FADE - R_CORE), 0.0, 1.0).astype(np.float32)
        a = (d * fade * 0.97)[..., None]
        sub[:] = sub * (1.0 - a)  # 墨色是纯黑，直接压黑即可
        print("eye", (cx, cy), "before", ink_stats(gray, cx, cy), "after", ink_stats(
            cv2.cvtColor(out, cv2.COLOR_RGB2GRAY), cx, cy))
    Image.fromarray(out).save(DST, optimize=True)
    print("saved", DST)


if __name__ == "__main__":
    main()
