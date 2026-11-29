"""Cut a white-background AI obstacle into RGBA with a clean edge.

Flood-fill from the borders through near-white pixels (4-connected), so white
highlights inside the subject stay opaque. Erode the mask 1 px to kill the
white fringe, soft-alpha the rim, crop to bbox.
"""
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageFilter


def cut(src: str, dst: str, thresh: int = 238, max_side: int = 640) -> None:
    im = Image.open(src).convert('RGB')
    a = np.array(im)
    h, w = a.shape[:2]
    near_white = (a.min(axis=2) >= thresh)
    bg = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if near_white[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if near_white[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= ny < h and 0 <= nx < w and near_white[ny, nx] and not bg[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))
    alpha = np.where(bg, 0, 255).astype(np.uint8)
    out = Image.fromarray(np.dstack([a, alpha]), 'RGBA')
    # 1 px erosion kills the white anti-alias fringe outside the ink contour.
    out.putalpha(out.split()[3].filter(ImageFilter.MinFilter(3)))
    out.putalpha(out.split()[3].filter(ImageFilter.GaussianBlur(0.6)))
    bbox = out.split()[3].getbbox()
    if bbox:
        out = out.crop(bbox)
    if max(out.size) > max_side:
        out.thumbnail((max_side, max_side), Image.LANCZOS)
    out.save(dst)
    print('CUT', dst, out.size)


if __name__ == '__main__':
    cut(sys.argv[1], sys.argv[2],
        int(sys.argv[3]) if len(sys.argv) > 3 else 238)
