"""乌龟撞晕概念 GIF（不看游戏画面，纯拼图层）。

制作人 2026-11-26 给的四张图（同一张 4041x2191 画布）：
  乌龟撞击-整体效果.png  身体 + 头 + 蝴蝶眼（位置参考）
  乌龟撞晕头.png         撞晕后的头（盖掉旧头/旧眼）
  乌龟撞击-左眼.png      眼睛（单独一层）
  乌龟撞击-右眼.png      眼睛（单独一层）
特效借兔子的 兔子撞晕-特效.png。

动画：撞击抖动 -> 头上转圈的两只眼 + 兔子那套星星特效。
输出 screenshots/turtle-hit-preview.gif（宽 460，约 1 s 循环）。
"""
import math
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEET = os.path.join(ROOT, "art_source", "sheets")

BODY = "乌龟撞击-整体效果.png"
HEAD = "乌龟撞晕头.png"
EYE_L = "乌龟撞击-左眼.png"
EYE_R = "乌龟撞击-右眼.png"
FX = "兔子撞晕-特效.png"

# 取景：只留乌龟和特效
CROP = (2180, 300, 3400, 1180)
OUT = os.path.join(ROOT, "screenshots", "turtle-hit-preview.gif")

N = 12
FPS = 12


def load(name: str) -> Image.Image:
    return Image.open(os.path.join(SHEET, name)).convert("RGBA")


def rotated(layer: Image.Image, center, angle: float, scale: float = 1.0) -> Image.Image:
    """绕画布坐标 center 旋转/缩放一层，返回同尺寸画布。"""
    out = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    if abs(angle) < 0.01 and abs(scale - 1.0) < 0.001:
        return layer
    bb = layer.split()[3].getbbox()
    if bb is None:
        return layer
    piece = layer.crop(bb)
    pw, ph = piece.size
    k = scale
    piece = piece.resize((max(1, int(pw * k)), max(1, int(ph * k))), Image.LANCZOS)
    piece = piece.rotate(angle, resample=Image.BICUBIC, expand=True)
    cx = (bb[0] + bb[2]) * 0.5
    cy = (bb[1] + bb[3]) * 0.5
    out.alpha_composite(piece, (int(cx - piece.width * 0.5), int(cy - piece.height * 0.5)))
    return out


def main() -> None:
    body = load(BODY)
    head = load(HEAD)
    eye_l = load(EYE_L)
    eye_r = load(EYE_R)
    fx = load(FX)

    # 头的图层直接盖在整体效果上（换头，同时盖掉参考图里的旧眼睛）
    base = body.copy()
    # 底图的右眼螺旋比新头的轮廓更靠右，先抹掉露出来的那一小块，再压新头。
    from PIL import ImageDraw
    cut = Image.new("L", base.size, 255)
    d = ImageDraw.Draw(cut)
    d.rectangle([3020, 690, 3070, 810], fill=0)
    a = base.split()[3]
    from PIL import ImageChops
    a = ImageChops.multiply(a, cut)
    base.putalpha(a)
    base.alpha_composite(head)
    # 龟壳压回脖子根部：把壳这一块单独提出来，画在头之后，
    # 脖子就“从壳后面长出来”，而不是整颗头贴在壳上面。
    # 壳沿要盖住脖子：这里一直取到壳沿外缘 2745（包含那圈浅木色边），
    # 和游戏里“头在壳后面”的层级一致。
    shell = body.crop((2245, 700, 2745, 1015))
    base.alpha_composite(shell, (2245, 700))

    eye_l_bb = eye_l.split()[3].getbbox()
    eye_r_bb = eye_r.split()[3].getbbox()
    el_c = ((eye_l_bb[0] + eye_l_bb[2]) * 0.5, (eye_l_bb[1] + eye_l_bb[3]) * 0.5)
    er_c = ((eye_r_bb[0] + eye_r_bb[2]) * 0.5, (eye_r_bb[1] + eye_r_bb[3]) * 0.5)

    # 兔子的特效：缩到乌龟头右上方
    fx_bb = fx.split()[3].getbbox()
    fx_piece = fx.crop(fx_bb)
    fx_k = 380.0 / fx_piece.height
    fx_piece = fx_piece.resize(
        (max(1, int(fx_piece.width * fx_k)), max(1, int(fx_piece.height * fx_k))),
        Image.LANCZOS)
    fx_pos = (3110 - fx_piece.width // 2, 740 - fx_piece.height // 2)

    frames, durations = [], []
    for i in range(N):
        t = i / float(N)
        # 撞击抖动：前 4 帧左右晃，后面收敛
        amp = 6.0 * (1.0 - min(1.0, i / 4.0))
        dx = math.sin(i * 2.1) * amp
        dy = math.cos(i * 1.7) * amp * 0.6
        rot = math.sin(i * 1.9) * 2.2 * (1.0 - min(1.0, i / 6.0))

        canvas = Image.new("RGBA", body.size, (0, 0, 0, 0))
        # 身体+头整体轻转
        canvas.alpha_composite(rotated(base, (2640, 860), rot))
        # 眼睛反方向转圈
        eye_ang = t * 360.0
        canvas.alpha_composite(rotated(eye_l, el_c, eye_ang))
        canvas.alpha_composite(rotated(eye_r, er_c, -eye_ang))
        # 特效：脉冲 + 缓慢自转
        pulse = 1.0 + 0.10 * math.sin(t * math.tau * 2.0)
        fp = fx_piece.resize((int(fx_piece.width * pulse), int(fx_piece.height * pulse)),
                             Image.LANCZOS)
        fp = fp.rotate(t * 40.0, resample=Image.BICUBIC, expand=True)
        fx_layer = Image.new("RGBA", body.size, (0, 0, 0, 0))
        fx_layer.alpha_composite(fp, (fx_pos[0], fx_pos[1]))
        if i < 4:
            a = fx_layer.split()[3].point(lambda v: int(v * (0.55 + 0.15 * i)))
            fx_layer.putalpha(a)
        canvas.alpha_composite(fx_layer)

        # 整体位移
        moved = Image.new("RGBA", body.size, (0, 0, 0, 0))
        moved.alpha_composite(canvas, (int(dx), int(dy)))
        frames.append(moved.crop(CROP).convert("RGB"))
        durations.append(int(1000 / FPS))

    w, h = frames[0].size
    k = 460.0 / w
    frames = [f.resize((460, max(1, int(h * k))), Image.LANCZOS) for f in frames]
    frames[0].save(OUT, save_all=True, append_images=frames[1:], duration=durations,
                   loop=0, optimize=True)
    print("saved", OUT, len(frames))


if __name__ == "__main__":
    main()
