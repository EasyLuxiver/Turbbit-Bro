# -*- coding: utf-8 -*-
"""Seagull / shark candidate sheet for producer QC (S1-S5, K1-K5)."""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
GEN = ROOT / "art_source/scene/generated"
OUT = ROOT / "docs/reports/ai_art_completion/BIRD-SHARK-CANDIDATES-2026-11-22.png"
MANIFEST = ROOT / "docs/reports/ai_art_completion/BIRD-SHARK-CANDIDATES-2026-11-22.json"

BIRDS = [
    ("S1", "俯冲（基础版）", "obstacle_seagull.png"),
    ("S2", "滑翔", "obstacle_seagull_v2.png"),
    ("S3", "急停扬翅", "obstacle_seagull_v3.png"),
    ("S4", "正面俯冲", "obstacle_seagull_v4.png"),
    ("S5", "栖在木桩", "obstacle_seagull_v5.png"),
]
SHARKS = [
    ("K1", "张口（基础版）", "obstacle_shark.png"),
    ("K2", "侧游", "obstacle_shark_v2.png"),
    ("K3", "自下上冲", "obstacle_shark_v3.png"),
    ("K4", "正面大嘴", "obstacle_shark_v4.png"),
    ("K5", "虎纹老鲨", "obstacle_shark_v5.png"),
]

COLS = 5
CELL_W, CELL_H = 316, 380
MARGIN = 30
HEADER = 128
SECTION = 52
FOOTER = 90
FONTS = [r"C:\Windows\Fonts\msyh.ttc", r"C:\Windows\Fonts\msyhbd.ttc",
         r"C:\Windows\Fonts\simhei.ttf"]


def font(size: int):
    for p in FONTS:
        if Path(p).exists():
            try:
                return ImageFont.truetype(p, size)
            except OSError:
                pass
    return ImageFont.load_default()


def load(path: Path, box=(286, 280)) -> Image.Image | None:
    if not path.exists():
        return None
    im = Image.open(path).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if r > 244 and g > 244 and b > 244:
                px[x, y] = (r, g, b, 0)
    bbox = im.split()[3].getbbox()
    if bbox:
        im = im.crop(bbox)
    im.thumbnail(box, Image.Resampling.LANCZOS)
    return im


def main() -> int:
    W = MARGIN * 2 + COLS * CELL_W
    H = HEADER + SECTION + CELL_H * 2 + SECTION + FOOTER
    sheet = Image.new("RGB", (W, H), (246, 241, 230))
    d = ImageDraw.Draw(sheet)
    ink, muted, accent = (52, 44, 36), (96, 86, 74), (176, 96, 44)
    d.text((MARGIN, 26), "TURBBIT BRO! · 海鸥 / 鲨鱼 候选（制作人质检）",
           font=font(32), fill=ink)
    d.text((MARGIN, 72),
           "每张都是 AI 底稿：先选造型，再让画师重画粗墨线、清边、补 12fps 状态帧。",
           font=font(20), fill=muted)
    d.text((MARGIN, 100),
           "S=海鸥（LOW_BIRD，2× 320×240）；K=鲨鱼（SHARK，2× 200×440）。选定后告诉我编号。",
           font=font(18), fill=accent)

    manifest = {"bird": [], "shark": []}
    y = HEADER
    for title, items, key in (("海鸥 SEAGULL", BIRDS, "bird"),
                              ("鲨鱼 SHARK", SHARKS, "shark")):
        d.text((MARGIN, y + 10), title, font=font(24), fill=accent)
        y += SECTION
        for i, (code, pose, fname) in enumerate(items):
            x0 = MARGIN + i * CELL_W
            chosen = code in ("S2", "K5")
            d.rounded_rectangle((x0 + 8, y + 6, x0 + CELL_W - 8, y + CELL_H - 8),
                                radius=12, fill=(255, 252, 244),
                                outline=(196, 132, 40) if chosen else (214, 198, 172),
                                width=4 if chosen else 2)
            im = load(GEN / fname)
            if im is not None:
                sheet.paste(im, (x0 + (CELL_W - im.width) // 2,
                                 y + 22 + (280 - im.height) // 2), im)
            else:
                d.text((x0 + 40, y + 140), "缺图", font=font(22), fill=(190, 60, 50))
            d.text((x0 + 18, y + 306), "%s  %s" % (code, pose), font=font(20),
                   fill=(196, 132, 40) if chosen else ink)
            if chosen:
                d.text((x0 + 200, y + 306), "★ 选定", font=font(18),
                       fill=(196, 132, 40))
            d.text((x0 + 18, y + 336), fname, font=font(13), fill=muted)
            manifest[key].append({"code": code, "pose": pose,
                                  "file": str((GEN / fname).relative_to(ROOT))})
        y += CELL_H

    d.line((MARGIN, H - FOOTER + 8, W - MARGIN, H - FOOTER + 8),
           fill=(214, 198, 172), width=2)
    d.text((MARGIN, H - FOOTER + 22),
           "质检要点：侧视可读、轮廓干净、嘴/翅不糊、颜色同沙贝+水墨线；鲨鱼保留咬点高度，海鸥保留俯冲带。",
           font=font(18), fill=muted)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2),
                        encoding="utf-8")
    missing = [n for _, _, n in BIRDS + SHARKS if not (GEN / n).exists()]
    print("VARIANT SHEET", OUT, sheet.size, "missing", missing)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
