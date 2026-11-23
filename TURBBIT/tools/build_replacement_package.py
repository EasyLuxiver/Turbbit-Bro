# -*- coding: utf-8 -*-
"""Obstacle replacement package, following OBSTACLE-REPLACEMENT-LIST.md.

One cell per replacement row in that list. Each cell states which runtime
kind|identity it covers, so every in-game obstacle is accounted for even
when it is currently drawn procedurally.

FLOATING_LOG is excluded on purpose (producer-supplied, per 2026-11-22).
"""
from __future__ import annotations

import json
import shutil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
SHEETS = ROOT / "art_source/sheets"
PKG = SHEETS / "obstacles_in_use"
GEN = ROOT / "art_source/scene/generated"
OUT = SHEETS / "ALL-OBSTACLES-2026-11-22.png"

# (code, title, source, covers, size, status, note)
ITEMS = [
    ("A", "巨型章鱼触手", GEN / "poison_tentacle.png",
     "HIGH_WALL|high_wall（Z1/Z2/Z3 全部）",
     "2× 320×840", "贴图在用",
     "全高墙统一触手；墙楣另用毒气泡；不挡 116–270"),
    ("B", "河豚（鼓气）", GEN / "pufferfish.png",
     "SURFACE_ROCK（全部身份）",
     "2× 320×192", "贴图在用",
     "低岩全身份统一河豚；身体底边坐水线 300"),
    ("C", "螃蟹钳", GEN / "obstacle_crab_claw.png",
     "LOW_BEAM|dock_beam（Z1/Z2/Z3）",
     "2× 440×300", "替换底稿",
     "钳口对齐 140–240；Z2 也用蟹钳，不再单列"),
    ("D", "巨蚌（水门）", GEN / "clam.png",
     "DIVE_GATE|reef_arch + sluice_gate",
     "2× 520×480", "贴图在用",
     "全水门统一巨蚌；Z2 船闸也可保留原画"),
    ("E", "海鸥（S2 滑翔）", GEN / "obstacle_seagull_v2.png",
     "LOW_BIRD|diving_gull + cargo_net",
     "2× 320×240", "选定底稿 S2",
     "货网按决定统一换海鸥；全区域用 S2"),
    ("F", "虎鲨（K5 虎纹）", GEN / "obstacle_shark_v5.png",
     "SHARK|reef_shark + canal_eel（备注）",
     "2× 200×440", "选定底稿 K5",
     "礁鲨用 K5；Z2 鳗鱼清单未列，暂保留/复用"),
]

EXCLUDED = [
    "FLOATING_LOG|drift_log（8 组）：制作人浮木，按你的要求不列入替换包。",
    "鲸尾：原为 Z2 HIGH_WALL 备选；你决定全部换触手，已撤掉。",
    "Z2 船闸 / 水渠鳗鱼：清单允许保留原程序绘制，未单独出图。",
]

RUNTIME_MAP = [
    ("DIVE_GATE|reef_arch", "D 巨蚌"),
    ("DIVE_GATE|sluice_gate", "D 巨蚌（或保留船闸）"),
    ("HIGH_WALL|high_wall", "A 章鱼触手（全区域）"),
    ("LOW_BEAM|dock_beam", "C 螃蟹钳（全区域）"),
    ("LOW_BIRD|diving_gull", "E 海鸥 S2"),
    ("LOW_BIRD|cargo_net", "E 海鸥 S2（已确定）"),
    ("SHARK|reef_shark", "F 虎鲨 K5"),
    ("SHARK|canal_eel", "F 备注：清单未单列，暂保留或复用 K5"),
    ("SURFACE_ROCK|buoy", "B 河豚"),
    ("SURFACE_ROCK|drift_crate", "B 河豚"),
    ("SURFACE_ROCK|mooring_pontoon", "B 河豚"),
    ("SURFACE_ROCK|sea_rock", "B 河豚"),
    ("FLOATING_LOG|drift_log", "不替换（制作人浮木）"),
]

COLS = 3
CELL_W, CELL_H = 520, 500
MARGIN = 34
HEADER = 166
FOOTER = 150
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


def load_vis(path: Path, box=(470, 330)) -> Image.Image | None:
    if not path.exists():
        return None
    im = Image.open(path).convert("RGBA")
    if im.split()[3].getextrema()[0] >= 250:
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
    if PKG.exists():
        shutil.rmtree(PKG)
    PKG.mkdir(parents=True)
    manifest = {"package": str(PKG), "items": [], "excluded": [],
                "runtime_map": []}
    for code, title, src, covers, size, status, note in ITEMS:
        if not src.exists():
            print("MISSING", code, src)
            continue
        ext = src.suffix.lower()
        dst = PKG / ("%s_%s%s" % (code, title.replace(" ", "_")
                                  .replace("/", "_"), ext))
        shutil.copy2(src, dst)
        manifest["items"].append({
            "code": code, "title": title, "file": str(dst.relative_to(ROOT)),
            "source": str(src.relative_to(ROOT)), "covers": covers,
            "size_2x": size, "status": status, "note": note,
        })
    for e in EXCLUDED:
        manifest["excluded"].append(e)
    for a, b in RUNTIME_MAP:
        manifest["runtime_map"].append({"identity": a, "replacement": b})

    rows = (len(ITEMS) + COLS - 1) // COLS
    W = MARGIN * 2 + COLS * CELL_W
    H = HEADER + rows * CELL_H + FOOTER
    sheet = Image.new("RGB", (W, H), (246, 241, 230))
    d = ImageDraw.Draw(sheet)
    ink, muted, accent = (52, 44, 36), (96, 86, 74), (176, 96, 44)
    d.text((MARGIN, 26),
           "TURBBIT BRO! · 全部障碍替换清单 / OBSTACLE REPLACEMENT LIST",
           font=font(31), fill=ink)
    d.text((MARGIN, 72),
           "按《OBSTACLE-REPLACEMENT-LIST》的替换物出图；每格标明它覆盖的运行时 kind|identity。"
           "浮木按你的要求不列入。",
           font=font(18), fill=muted)
    d.text((MARGIN, 100),
           "“贴图在用”=当前 race 已画；“替换底稿”=当前程序绘制，这是给它的替换；S2/K5 是已选定。",
           font=font(18), fill=accent)

    for i, (code, title, src, covers, size, status, note) in enumerate(ITEMS):
        x0 = MARGIN + (i % COLS) * CELL_W
        y0 = HEADER + (i // COLS) * CELL_H
        chosen = "选定" in status
        active = status.startswith("贴图")
        border = (196, 132, 40) if chosen else (
            (70, 128, 150) if active else (214, 198, 172))
        d.rounded_rectangle((x0 + 8, y0 + 6, x0 + CELL_W - 8, y0 + CELL_H - 10),
                            radius=12, fill=(255, 252, 244), outline=border,
                            width=4 if chosen else 2)
        im = load_vis(src)
        if im is not None:
            sheet.paste(im, (x0 + (CELL_W - im.width) // 2,
                             y0 + 18 + (330 - im.height) // 2), im)
        d.text((x0 + 18, y0 + 360), "%s  %s" % (code, title), font=font(20), fill=ink)
        d.text((x0 + 18, y0 + 392), covers, font=font(14), fill=muted)
        d.text((x0 + 18, y0 + 416), "2× %s" % size.replace("2× ", ""),
               font=font(14), fill=muted)
        d.text((x0 + 18, y0 + 440), note, font=font(13), fill=muted)
        d.text((x0 + 18, y0 + 468), status, font=font(14),
               fill=(196, 132, 40) if chosen else accent)

    fy = H - FOOTER + 10
    d.line((MARGIN, fy, W - MARGIN, fy), fill=(214, 198, 172), width=2)
    for i, e in enumerate(EXCLUDED):
        d.text((MARGIN, fy + 12 + i * 24), e, font=font(14), fill=muted)
    d.text((MARGIN, fy + 96),
           "运行时 13 个 kind|identity 的逐条对照见 ALL-OBSTACLES-RUNTIME-MAP-2026-11-22.png",
           font=font(15), fill=accent)

    sheet.save(OUT)
    (PKG / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    (PKG / "README.md").write_text(
        "# 全部障碍替换包（2026-11-22）\n\n"
        "依据：`docs/reports/ai_art_completion/OBSTACLE-REPLACEMENT-LIST.md`。\n"
        "浮木按制作人要求不列入。\n\n"
        "## 替换行\n\n"
        + "\n".join("- **%s %s**（%s）— 覆盖 `%s`；%s\n  - 源：`%s`"
                    % (it["code"], it["title"], it["status"], it["covers"],
                       it["note"], it["source"]) for it in manifest["items"])
        + "\n\n## 运行时 identity → 替换\n\n"
        + "\n".join("- `%s` → %s" % (m["identity"], m["replacement"])
                    for m in manifest["runtime_map"])
        + "\n\n## 排除\n\n"
        + "\n".join("- %s" % e for e in manifest["excluded"])
        + "\n\n总览图：`../ALL-OBSTACLES-2026-11-22.png`\n"
        + "运行时身份对照：`../ALL-OBSTACLES-RUNTIME-MAP-2026-11-22.png`\n",
        encoding="utf-8")
    print("PACKAGE", PKG, "items", len(manifest["items"]))
    print("SHEET", OUT, sheet.size)
    missing = [i[0] for i in ITEMS if not i[2].exists()]
    print("MISSING", missing)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
