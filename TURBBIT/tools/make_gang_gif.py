"""暴躁河豚黑帮：概念 GIF（不抓游戏画面）。

2026-11-25 第二版，按制作人的反馈重做：
- 站位：第一排上下两只（中间留竖缝），第二排水平中线一只，形成"好像能挤过去"的假象；
- 出场：三只从中心弹开到各自站位；
- 红脸：只在额头一个红色怒气符号，不是全身红、不外发光；
- 离场：往下游，一直游出屏幕，不淡出；
- 两段：先演示从缝里穿过去，再演示撞上被顶回去。

输出 screenshots/gang-blackgang.gif（640x360，约 4 秒）。
"""
import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 640, 360
FPS = 12


def water() -> Image.Image:
    im = Image.new("RGB", (W, H))
    dr = ImageDraw.Draw(im)
    for y in range(H):
        f = y / float(H)
        dr.rectangle([0, y, W, y + 1],
                     fill=(int(196 - 18 * f), int(230 - 12 * f), int(248 - 6 * f)))
    return im


def load(path: str, size: int) -> Image.Image:
    im = Image.open(os.path.join(ROOT, path)).convert("RGBA")
    bb = im.split()[3].getbbox()
    im = im.crop(bb)
    k = size / float(im.width)
    return im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)


SYMBOL = None


def anger_mark(im: Image.Image) -> Image.Image:
    """额头涨红：提亮红通道（不叠深红），位置回到上一版（大眼正上方），不旋转。"""
    import numpy as np
    from PIL import ImageFilter
    w, h = im.size
    mask = Image.new("L", im.size, 0)
    md = ImageDraw.Draw(mask)
    rw, rh = w * 0.30, h * 0.085
    md.ellipse([w * 0.42 - rw, h * 0.22 - rh, w * 0.42 + rw, h * 0.22 + rh], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(w * 0.05))
    a = np.asarray(im).astype(np.float32)
    m = np.asarray(mask).astype(np.float32) / 255.0
    m *= (a[..., 3] > 40)
    k = m * 0.70
    a[..., 0] = a[..., 0] + (255.0 - a[..., 0]) * 0.52 * k
    a[..., 1] = a[..., 1] * (1.0 - 0.40 * k)
    a[..., 2] = a[..., 2] * (1.0 - 0.48 * k)
    out = Image.fromarray(a.clip(0, 255).astype("uint8"), "RGBA")
    sym = SYMBOL
    if sym is not None:
        sw = int(w * 0.34)
        sh = int(sym.height * sw / sym.width)
        s2 = sym.resize((sw, sh), Image.LANCZOS)
        out.alpha_composite(s2, (int(w * 0.42 - s2.width * 0.5),
                                 int(h * 0.22 - s2.height * 0.5)))
    return out


def turtle() -> Image.Image:
    shell = load("art_source/turtle/龟壳.png", 104)
    head = load("art_source/turtle/乌龟头.png", 50)
    c = Image.new("RGBA", (shell.width + head.width // 2,
                           max(shell.height, head.height) + 8), (0, 0, 0, 0))
    c.alpha_composite(shell, (0, 6))
    c.alpha_composite(head, (shell.width - head.width // 3, 0))
    return c


def main() -> None:
    global SYMBOL
    SYMBOL = Image.open(os.path.join(ROOT, 'art_source/sheets/生气符号.png')).convert('RGBA')
    puff = anger_mark(load("assets/art/puffer1124_03.png", 108))
    GX, GY = 320.0, 190.0
    frames, ms = [], []
    FPS_ = 12
    N = 54
    for i in range(N):
        t = i / float(FPS_)
        # 0-0.55 从中心弹开；0.55-2.6 浮动待机；2.6 起往下游出屏（不淡出）
        pop = min(1.0, max(0.0, (t - 0.45) / 0.70))
        c1 = 1.70158
        c3 = c1 + 1.0
        pe = 1.0 + c3 * (pop - 1.0) ** 3 + c1 * (pop - 1.0) ** 2
        bob = math.sin(t * 3.4) * 5.0
        sink = 0.0
        slots = [(0.0, -78.0), (0.0, 78.0), (150.0, 0.0)]
        bg = water().convert("RGBA")
        d = ImageDraw.Draw(bg)
        squeeze = 0.0
        if 0.42 < t < 1.05:
            q = (t - 0.42) / 0.63
            squeeze = math.sin(q * math.pi) * 1.0
        for si, (dx, dy) in enumerate(slots):
            # si=2 是中间那只：先出现；另外两只延迟 0.28 s 从它身后弹出
            dly = 0.0 if si == 2 else 0.28
            p_e = min(1.0, max(0.0, (t - 0.30 - dly) / 0.45))
            ec = 1.70158
            e3 = ec + 1.0
            pe_i = 1.0 + e3 * (p_e - 1.0) ** 3 + ec * (p_e - 1.0) ** 2
            px = GX + dx * clampf(pe_i)
            if si == 2:
                px += 7.0 * squeeze          # 后排往后缩
            else:
                dy -= 3.0 * squeeze          # 前排往中间挤
            py = GY + dy * clampf(pe_i) + bob + sink
            if py - puff.height * 0.5 > H:
                continue
            sq = 1.0 + 0.16 * math.exp(-((p_e - 0.75) ** 2) / 0.02)
            if si == 2:
                sq *= 1.0 - 0.14 * squeeze   # 被抽离：纵向被压
            im = puff
            if abs(sq - 1.0) > 0.005:
                im = im.resize((int(im.width * (2.0 - sq)), int(im.height * sq)),
                               Image.LANCZOS)
            bg.alpha_composite(im, (int(px - im.width / 2), int(py - im.height / 2)))
        frames.append(bg.convert("RGB"))
        ms.append(int(1000 / FPS_))
    out = os.path.join(ROOT, "screenshots", "gang-blackgang.gif")
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=ms,
                   loop=0, optimize=True)
    print("saved", out, len(frames))


def clampf(v: float) -> float:
    return max(0.0, min(1.0, v))


if __name__ == "__main__":
    main()
