"""微信专用版河豚 GIF（白底、减帧）：微信 GIF 解码器把 <100ms 的帧按 100ms 播，
所以帧数=时长。8 帧、每帧 100ms、末尾停 400ms：
  预备压扁 → 561 → 600 → 671（砰）→ 725 过冲 → 655 回落 → 678 回弹 → 671 停住。
输出 screenshots/puffer-1124-wechat.gif
"""
import importlib.util
import os
from PIL import Image

spec = importlib.util.spec_from_file_location(
    "pk", r"d:\GAMESTUDIO\TURBBIT\tools\make_puffer_silk_1124.py")
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)

T = m.TARGET_H
P = m.POSES
small_h = T[0] * 0.92

seq = [
    m.load_pose(P[0], small_h),                # 小：第 1 帧，先让人看清“没鼓”
    m.load_pose(P[0], small_h, 1.05, 0.93),    # 小：第 2 帧压扁蓄力
    m.load_pose(P[5], T[5]),                   # 下一帧直接到最大（+32%）= 嘭
    m.load_pose(P[5], T[5] * 1.045),           # 701 略过冲
    m.load_pose(P[5], T[5] * 0.99, 1.01),      # 664 轻回落
    m.load_pose(P[5], T[5] * 1.005, 0.997),    # 674 收回
    m.load_pose(P[5], T[5]),                   # 撑住
]
ms = [100] * 6 + [830]  # 总长对齐旧版丝滑 GIF 的 1430ms

W = int(round(m.WORK_W * m.SCALE))
H = int(round(m.WORK_H * m.SCALE))
figs = []
for im in seq:
    bg = Image.new("RGB", (W, H), (255, 255, 255))
    sm = m.down(im)
    bg.paste(sm, (0, 0), sm)
    figs.append(bg)

out = os.path.join(m.OUT, "puffer-1124-wechat.gif")
figs[0].save(out, save_all=True, append_images=figs[1:], duration=ms, loop=0, optimize=True)
print("saved", out, "frames", len(seq), "total_ms", sum(ms))
