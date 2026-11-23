# -*- coding: utf-8 -*-
"""Runtime identity -> replacement map, one row per in-game obstacle identity."""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art_source/sheets/ALL-OBSTACLES-RUNTIME-MAP-2026-11-22.png"

ROWS = [
    ("DIVE_GATE", "reef_arch", "5", "Z1/Z3", "巨蚌贴图", "D 巨蚌"),
    ("DIVE_GATE", "sluice_gate", "3", "Z2", "程序船闸", "D 巨蚌（或保留船闸）"),
    ("HIGH_WALL", "high_wall", "3", "Z1/Z2/Z3", "触手贴图", "A 章鱼触手（全区域）"),
    ("LOW_BEAM", "dock_beam", "8", "Z1/Z2/Z3", "程序木梁+蟹", "C 螃蟹钳（全区域）"),
    ("LOW_BIRD", "diving_gull", "7", "Z1/Z3", "程序海鸥", "E 海鸥 S2"),
    ("LOW_BIRD", "cargo_net", "4", "Z2", "程序货网", "E 海鸥 S2（已确定）"),
    ("SHARK", "reef_shark", "4", "Z1/Z3", "程序鲨鱼", "F 虎鲨 K5"),
    ("SHARK", "canal_eel", "2", "Z2", "程序鳗鱼", "F 备注：暂保留或复用 K5"),
    ("SURFACE_ROCK", "buoy", "1", "Z1", "程序浮标", "B 河豚"),
    ("SURFACE_ROCK", "drift_crate", "5", "Z3", "程序货箱", "B 河豚"),
    ("SURFACE_ROCK", "mooring_pontoon", "1", "Z2", "程序浮台", "B 河豚"),
    ("SURFACE_ROCK", "sea_rock", "3", "Z2", "河豚贴图", "B 河豚"),
    ("FLOATING_LOG", "drift_log", "8", "Z1/Z2/Z3", "制作人浮木", "不替换"),
]

W, ROW_H = 1680, 52
MARGIN = 30
HEADER = 120
FOOTER = 90
FONTS = [r"C:\Windows\Fonts\msyh.ttc", r"C:\Windows\Fonts\simhei.ttf"]


def font(size: int):
    for p in FONTS:
        if Path(p).exists():
            try:
                return ImageFont.truetype(p, size)
            except OSError:
                pass
    return ImageFont.load_default()


def main() -> int:
    H = HEADER + ROW_H * len(ROWS) + FOOTER
    im = Image.new("RGB", (W, H), (246, 241, 230))
    d = ImageDraw.Draw(im)
    ink, muted, accent = (52, 44, 36), (96, 86, 74), (176, 96, 44)
    d.text((MARGIN, 24), "TURBBIT BRO! · 游戏内所有障碍身份 → 替换对照",
           font=font(30), fill=ink)
    d.text((MARGIN, 68),
           "来源：LevelData.groups() 解析后的 13 个 kind|identity（含浮木）。"
           "“组数”是整条赛道出现次数。",
           font=font(18), fill=muted)
    cols = [MARGIN, 290, 660, 790, 960, 1180]
    heads = ["KIND", "IDENTITY", "组数", "区域", "当前画法", "替换"]
    for i, h in enumerate(heads):
        d.text((cols[i], HEADER - 30), h, font=font(18), fill=accent)
    d.line((MARGIN, HEADER - 6, W - MARGIN, HEADER - 6),
           fill=(214, 198, 172), width=2)
    for r, (kind, ident, count, zone, current, repl) in enumerate(ROWS):
        y = HEADER + r * ROW_H
        if r % 2:
            d.rectangle((MARGIN - 8, y - 4, W - MARGIN + 8, y + ROW_H - 8),
                        fill=(252, 248, 239))
        vals = [kind, ident, count, zone, current, repl]
        for i, v in enumerate(vals):
            col = (190, 60, 50) if (ident == "drift_log" and i == 5) else ink
            d.text((cols[i], y + 6), v, font=font(17), fill=col)
    fy = H - FOOTER + 12
    d.line((MARGIN, fy, W - MARGIN, fy), fill=(214, 198, 172), width=2)
    d.text((MARGIN, fy + 14),
           "说明：A–F 对应 ALL-OBSTACLES-2026-11-22.png；同一替换物覆盖多个运行时身份。",
           font=font(16), fill=muted)
    d.text((MARGIN, fy + 42),
           "浮木 8 组按制作人要求不替换；其余 12 个身份全部有对应替换行。",
           font=font(16), fill=accent)
    im.save(OUT)
    print("MAP", OUT, im.size, "rows", len(ROWS))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
