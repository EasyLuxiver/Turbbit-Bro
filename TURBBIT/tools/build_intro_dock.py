"""Bake Producer-chosen side-view pier (dock_side_01) into two runtime strips.

Output:
  assets/art/intro_dock_back.png   deck band + underwater piling stubs
  assets/art/intro_dock_front.png  the four-post piling tops (drawn ABOVE actors,
                                   so rabbit/turtle are occluded when passing)

World mapping is fixed here; race.gd must use the same constants that this
script prints at the end.
"""
from PIL import Image, ImageOps

SRC = r"d:\GAMESTUDIO\TURBBIT\docs\reports\dock-candidates-side\dock_side_01.png"
OUT_BACK = r"d:\GAMESTUDIO\TURBBIT\assets\art\intro_dock_back.png"
OUT_FRONT = r"d:\GAMESTUDIO\TURBBIT\assets\art\intro_dock_front.png"

# art -> world scale (Producer asked for "a bit bigger")
S = 0.52
# texture pixels per world pixel (2x for crisp upscale at 1080p)
PX = 2.0
# world strip rect
W_LEFT = -2400.0
W_RIGHT = 400.0
# art row 148 = deck top edge; feet sit at DECK=230
DECK = 238.0  # 角色脚底线：整体下沉 8 px，甲板下沿浸进水里
DECK_TOP_W = DECK - 19.0 * S
W_TOP = DECK_TOP_W + (99 - 148) * S
W_BOTTOM = 320.0
# art x 831 = right end of the pier -> world 390
ART_RIGHT = 831.0
W_END = 390.0

# clean deck slices (no posts)
DECK_SLICES = [(254, 349), (402, 521), (574, 713)]
DECK_ROWS = (148, 284)
CAP = (770, 831)
POST_CROP = (341, 99, 412, 313)  # PIL box: left, upper, right, lower
POST_TOP = 99
POST_BODY_X = (348, 404)   # below-deck body width in art x
POST_ROPE_X = (343, 410)   # rope wings above deck
POST_BODY_WORLD = (401 - 350) * S
POST_PERIOD = 150.0
POST_LAST_CENTER = 352.0
POST_BOTTOM_W = DECK_TOP_W + (312 - 148) * S


def key_white(im):
    im = im.convert("RGBA")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, _a = px[x, y]
            m = min(r, g, b)
            if m >= 248:
                a = 0
            elif m <= 200:
                a = 255
            else:
                a = int((248 - m) / 48.0 * 255)
            px[x, y] = (r, g, b, a)
    return im


def art_to_tex(ax, ay):
    wx = W_END + (ax - ART_RIGHT) * S
    wy = DECK_TOP_W + (ay - 148) * S
    return (wx - W_LEFT) * PX, (wy - W_TOP) * PX


def scale_crop(im, box, keep_alpha=True):
    c = im.crop(box)
    if keep_alpha:
        c = key_white(c)
    f = S * PX
    return c.resize((max(1, round(c.width * f)), max(1, round(c.height * f))),
                    Image.LANCZOS)


def main():
    src = Image.open(SRC).convert("RGB")
    tw = round((W_RIGHT - W_LEFT) * PX)
    th = round((W_BOTTOM - W_TOP) * PX)
    back = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    front = Image.new("RGBA", (tw, th), (0, 0, 0, 0))

    # --- deck master strip: clean slices concatenated, mirror-tiled ---
    master = Image.new("RGBA", (sum(b - a for a, b in DECK_SLICES),
                                DECK_ROWS[1] - DECK_ROWS[0]), (0, 0, 0, 0))
    mx = 0
    for a, b in DECK_SLICES:
        piece = key_white(src.crop((a, DECK_ROWS[0], b, DECK_ROWS[1])))
        master.alpha_composite(piece, (mx, 0))
        mx += piece.width
    # right end cap
    cap = scale_crop(src, (CAP[0], DECK_ROWS[0], CAP[1], DECK_ROWS[1]))
    cap_f = S * PX
    cap_left = round((W_END + (CAP[0] - ART_RIGHT) * S - W_LEFT) * PX)
    # deck tile left edge in world must line up with art x of first slice
    tile_left_art = DECK_SLICES[0][0]
    tile_left = round((W_END + (tile_left_art - ART_RIGHT) * S - W_LEFT) * PX)
    mf = S * PX
    master_s = master.resize((round(master.width * mf), round(master.height * mf)),
                             Image.LANCZOS)
    x = -master_s.width
    mirror = False
    while x < cap_left + cap.width:
        piece = ImageOps.mirror(master_s) if mirror else master_s
        back.alpha_composite(piece, (x, round(art_to_tex(0, 148)[1])))
        x += master_s.width
        mirror = not mirror
    cap_top = round(art_to_tex(0, 148)[1])
    # 先把端头矩形挖空，再贴端头：甲板平铺到 390 之外的方角不会露出来。
    back.paste((0, 0, 0, 0), (cap_left, cap_top,
                              cap_left + cap.width, cap_top + cap.height))
    back.alpha_composite(cap, (cap_left, cap_top))

    # --- posts ---
    post = key_white(src.crop(POST_CROP))
    ppx = post.load()
    for yy in range(post.height):
        ay = POST_TOP + yy
        lo, hi = (POST_ROPE_X if ay < 152 else POST_BODY_X)
        for xx in range(post.width):
            ax = POST_CROP[0] + xx
            if ax < lo or ax > hi:
                r, g, b, _ = ppx[xx, yy]
                ppx[xx, yy] = (r, g, b, 0)
    f = S * PX
    post_s = post.resize((round(post.width * f), round(post.height * f)),
                         Image.LANCZOS)
    cx_w = POST_LAST_CENTER
    centers = []
    while cx_w >= W_LEFT - 100:
        centers.append(cx_w)
        cx_w -= POST_PERIOD
    left_art = POST_CROP[0]
    for c in centers:
        # center of the post body in art x = 375.5
        px = round((c + (left_art - 375.5) * S - W_LEFT) * PX)
        py = round(art_to_tex(0, POST_TOP)[1])
        front.alpha_composite(post_s, (px, py))
        # underwater continuation stub (dark, behind actors)
        body_l = c - POST_BODY_WORLD * 0.5
        body_r = c + POST_BODY_WORLD * 0.5
        x0 = round((body_l - W_LEFT) * PX)
        x1 = round((body_r - W_LEFT) * PX)
        y0 = round((POST_BOTTOM_W - 2.0 - W_TOP) * PX)
        y1 = round((W_BOTTOM - W_TOP) * PX)
        col = Image.new("RGBA", (max(1, x1 - x0), max(1, y1 - y0)),
                        (44, 62, 66, 235))
        back.alpha_composite(col, (x0, y0))

    # 甲板在水里的那一端（世界 x > 390）整体清空：木栈就在跳水点结束，
    # 不能让平铺的木纹越过端头露出一截方角。
    cut = round((W_END - W_LEFT) * PX)
    for layer in (back, front):
        layer.paste((0, 0, 0, 0), (cut, 0, layer.width, layer.height))

    back.save(OUT_BACK)
    front.save(OUT_FRONT)
    print("baked", back.size, front.size)
    print("RECT = Rect2(%.2f, %.2f, %.2f, %.2f)" %
          (W_LEFT, W_TOP, W_RIGHT - W_LEFT, W_BOTTOM - W_TOP))
    print("POST_BOTTOM_W=%.2f DECK_TOP_W=%.2f" % (POST_BOTTOM_W, DECK_TOP_W))


if __name__ == "__main__":
    main()
