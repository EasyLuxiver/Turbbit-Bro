"""在已批准的尾巴帧上做几何微调（2026-11-26）。

直接读 assets/art/turtle_tail/ 里制作人看过的帧，绕“扇根”旋转 / 缩放 / 平移，
再放回 396x378 画布——叶片形状不改，只改朝向和落点。

用法：
    python tools/tail_fit.py <out_dir> [scale] [dx] [dy] [root_x] [root_y] [rot_deg]

rot_deg 正数=逆时针（叶尖由“朝天”转向“朝后”）；dx/dy 是扇根在画布上的平移。
"""
import glob
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets/art/turtle_tail")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "screenshots/_tail_cand")
SCALE = float(sys.argv[2]) if len(sys.argv) > 2 else 1.0
DX = float(sys.argv[3]) if len(sys.argv) > 3 else 0.0
DY = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0
RX = float(sys.argv[5]) if len(sys.argv) > 5 else 300.0
RY = float(sys.argv[6]) if len(sys.argv) > 6 else 318.0
ROT = float(sys.argv[7]) if len(sys.argv) > 7 else 0.0
os.makedirs(OUT, exist_ok=True)

for p in sorted(glob.glob(os.path.join(SRC, "tail_rot_*.png"))):
    im = Image.open(p).convert("RGBA")
    if ROT != 0.0:
        im = im.rotate(ROT, resample=Image.BICUBIC, center=(RX, RY))
    w, h = im.size
    scaled = im.resize((max(1, int(round(w * SCALE))),
                        max(1, int(round(h * SCALE)))), Image.LANCZOS)
    canvas = Image.new("RGBA", (396, 378), (0, 0, 0, 0))
    # 缩放图里的扇根在 (RX*SCALE, RY*SCALE)，要落到 (RX+DX, RY+DY)
    canvas.alpha_composite(scaled, (int(round(RX + DX - RX * SCALE)),
                                    int(round(RY + DY - RY * SCALE))))
    canvas.save(os.path.join(OUT, os.path.basename(p)))
print("fit scale=%.2f dx=%.1f dy=%.1f rot=%.1f root=(%.0f,%.0f) -> %s"
      % (SCALE, DX, DY, ROT, RX, RY, OUT))
