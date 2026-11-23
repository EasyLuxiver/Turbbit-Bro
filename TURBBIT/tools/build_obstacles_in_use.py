# -*- coding: utf-8 -*-
"""Package every obstacle asset the game actually draws into art_source/sheets.

- obstacles_in_use/ : copies of the in-game textures, prefixed by obstacle kind
- selected_S2 / selected_K5 : producer-picked base art for the artist
- OBSTACLES-IN-USE-2026-11-22.png : labeled contact sheet
- README.md : mapping + procedural notes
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
OUT = SHEETS / "OBSTACLES-IN-USE-2026-11-22.png"

# (slug, copy_name, source, obstacle, note)
ITEMS = [
    ("pufferfish", "01_pufferfish_SURFACE_ROCK.png",
     GEN / "pufferfish.png", "SURFACE_ROCK", "低岩/河豚；判定 220/42/120"),
    ("clam", "02_clam_DIVE_GATE.png",
     GEN / "clam.png", "DIVE_GATE", "巨蚌水门；判定 170/180/180"),
    ("tentacle", "03_poison_tentacle_HIGH_WALL.png",
     GEN / "poison_tentacle.png", "HIGH_WALL", "章鱼触手柱；墙身 236/250/30"),
    ("bubble", "04_poison_bubble_HIGH_WALL_lintel.png",
     GEN / "poison_bubble.png", "HIGH_WALL", "墙楣/弹尖；判定 86/16/30"),
    ("crab", "05_crab_LOW_BEAM.png",
     GEN / "crab.png", "LOW_BEAM", "压在低梁上的螃蟹；判定 140/100/170"),
    ("log1", "06_log01_FLOATING_LOG.png",
     ROOT / "art_source/scene/floating_log/log_01_cut.png",
     "FLOATING_LOG", "制作人浮木 01；判定 158/200/32"),
    ("log2", "07_log02_FLOATING_LOG.png",
     ROOT / "art_source/scene/floating_log/log_02_cut.png",
     "FLOATING_LOG", "制作人浮木 02"),
    ("log3", "08_log03_FLOATING_LOG.png",
     ROOT / "art_source/scene/floating_log/log_03_cut.png",
     "FLOATING_LOG", "制作人浮木 03"),
    ("s2", "selected_S2_seagull_LOW_BIRD.png",
     GEN / "obstacle_seagull_v2.png", "LOW_BIRD（选定底稿）",
     "制作人选定 S2 滑翔；待画师重画线与补 4 态"),
    ("k5", "selected_K5_shark_SHARK.png",
     GEN / "obstacle_shark_v5.png", "SHARK（选定底稿）",
     "制作人选定 K5 虎纹老鲨；待画师重画线与补 3 态"),
]

PROCEDURAL = [
    ("LOW_BIRD（游戏内当前）", "程序绘制：海鸥/吊网/货网，无贴图；_draw_bird/_draw_state_net/_draw_cargo_net"),
    ("SHARK（游戏内当前）", "程序绘制：鲨鱼/水渠鳗鱼，无贴图；_draw_shark_pack_fx/_draw_canal_eel"),
    ("LOW_BEAM（梁体）", "程序绘制木梁；螃蟹贴图见 05"),
    ("SURFACE_ROCK 其它身份", "浮标/吊装箱/漂流货箱/浮桥为程序绘制"),
    ("未使用", "rock_01/02/04/05_cut.png 已加载但当前没有绘制调用，未打包"),
]

COLS = 4
CELL_W, CELL_H = 400, 420
MARGIN = 34
HEADER = 150
FOOTER = 170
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


def load_vis(path: Path, box=(340, 290)) -> Image.Image | None:
    if not path.exists():
        return None
    im = Image.open(path).convert("RGBA")
    # 白底生成图去白；制作人透明图保留 alpha。
    if not (im.split()[3].getextrema()[0] < 250):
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
    PKG.mkdir(parents=True, exist_ok=True)
    manifest = {"package": str(PKG), "items": [], "procedural": []}
    for slug, copy_name, src, kind, note in ITEMS:
        if not src.exists():
            print("MISSING", slug, src)
            continue
        dst = PKG / copy_name
        shutil.copy2(src, dst)
        manifest["items"].append({"slug": slug, "file": str(dst.relative_to(ROOT)),
                                  "source": str(src.relative_to(ROOT)),
                                  "obstacle": kind, "note": note})
    for a, b in PROCEDURAL:
        manifest["procedural"].append({"item": a, "note": b})

    rows = (len(ITEMS) + COLS - 1) // COLS
    W = MARGIN * 2 + COLS * CELL_W
    H = HEADER + rows * CELL_H + FOOTER
    sheet = Image.new("RGB", (W, H), (246, 241, 230))
    d = ImageDraw.Draw(sheet)
    ink, muted, accent = (52, 44, 36), (96, 86, 74), (176, 96, 44)
    d.text((MARGIN, 30), "TURBBIT BRO! · 游戏内实际使用的障碍物 / OBSTACLES IN USE",
           font=font(31), fill=ink)
    d.text((MARGIN, 76),
           "左侧 8 张是当前 race.tscn 直接绘制的贴图；S2 / K5 是制作人刚选定的海鸥/鲨鱼底稿（尚未替换进游戏）。",
           font=font(19), fill=muted)
    d.text((MARGIN, 106),
           "画师请以这些色块/粗墨线/水线锚点为准；白底生成图需重画线条并补透明边。",
           font=font(18), fill=accent)

    for i, (slug, copy_name, src, kind, note) in enumerate(ITEMS):
        x0 = MARGIN + (i % COLS) * CELL_W
        y0 = HEADER + (i // COLS) * CELL_H
        d.rounded_rectangle((x0 + 8, y0 + 6, x0 + CELL_W - 8, y0 + CELL_H - 10),
                            radius=12, fill=(255, 252, 244),
                            outline=(214, 198, 172), width=2)
        im = load_vis(src)
        if im is not None:
            sheet.paste(im, (x0 + (CELL_W - im.width) // 2,
                             y0 + 20 + (290 - im.height) // 2), im)
        d.text((x0 + 18, y0 + 318), kind, font=font(19), fill=ink)
        d.text((x0 + 18, y0 + 346), note, font=font(15), fill=muted)
        d.text((x0 + 18, y0 + 370), copy_name, font=font(12), fill=accent)

    fy = H - FOOTER + 16
    d.line((MARGIN, fy, W - MARGIN, fy), fill=(214, 198, 172), width=2)
    for i, (a, b) in enumerate(PROCEDURAL):
        d.text((MARGIN, fy + 12 + i * 26), "%s：%s" % (a, b), font=font(15),
               fill=muted)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    (PKG / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    (PKG / "README.md").write_text(
        "# 游戏内障碍物素材包（2026-11-22）\n\n"
        "本目录是 race.tscn 当前实际绘制的障碍贴图副本，命名前缀是判定类型。\n"
        "`selected_S2_*` / `selected_K5_*` 是制作人刚选定的海鸥/鲨鱼底稿，"
        "尚未替换进游戏。\n\n"
        "## 映射\n\n"
        + "\n".join("- `%s` ← `%s`（%s）" % (it["file"], it["source"], it["obstacle"])
                    for it in manifest["items"])
        + "\n\n## 程序绘制（无贴图）\n\n"
        + "\n".join("- %s：%s" % (p["item"], p["note"]) for p in manifest["procedural"])
        + "\n\n总览图：`../OBSTACLES-IN-USE-2026-11-22.png`\n",
        encoding="utf-8")
    print("PACKAGE", PKG, "items", len(manifest["items"]))
    print("SHEET", OUT, sheet.size)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
