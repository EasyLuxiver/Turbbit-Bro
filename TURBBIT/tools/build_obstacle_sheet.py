# -*- coding: utf-8 -*-
"""Build the obstacle replacement contact sheet for the artist.

Reads the AI base art + producer-supplied obstacles, trims white margins,
and lays them out with labels/specs. Output is a PNG sheet + JSON manifest.
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
GEN = ROOT / "art_source/scene/generated"
OUT = ROOT / "docs/reports/ai_art_completion/OBSTACLE-SHEET-2026-11-22.png"
MANIFEST = ROOT / "docs/reports/ai_art_completion/OBSTACLE-SHEET-2026-11-22.json"

ITEMS = [
    ("octopus_tentacle", "巨型章鱼触手", "HIGH_WALL",
     GEN / "obstacle_octopus_tentacle.png", "320×840 / 8–10 段程序摆动",
     "从屏幕下缘外伸；窗口 116–270 必须露出"),
    ("seagull", "海鸥（S2 滑翔）", "LOW_BIRD",
     GEN / "obstacle_seagull_v2.png", "320×240 / 4 态 @12fps",
     "制作人选定 S2（滑翔）；补俯冲/拉起/受击"),
    ("shark", "虎鲨（K5 虎纹）", "SHARK",
     GEN / "obstacle_shark_v5.png", "200×440 / 3 态 @12fps",
     "制作人选定 K5（虎纹老鲨）；保留咬点高度"),
    ("crab_claw", "螃蟹钳 / 吊钩", "LOW_BEAM",
     GEN / "obstacle_crab_claw.png", "440×300 / 夹合 4 帧",
     "钳口高度对齐 140–240；反下潜段画蟹腿"),
    ("pufferfish", "河豚（鼓气）", "SURFACE_ROCK",
     GEN / "pufferfish.png", "320×192 / 4+2 帧",
     "身体底边坐水线 300；刺不超过判定 20%"),
    ("clam", "巨蚌（水门）", "DIVE_GATE",
     GEN / "clam.png", "520×480 / 开合 4 帧",
     "开口中心对准判定框；壳缝下潜"),
    ("whale_tail", "鲸尾（Z2 高墙）", "HIGH_WALL",
     GEN / "whale_tail_raw.png", "400×640 / 抬尾 4 帧",
     "Z2 码头段身份；判定不变"),
    ("log", "漂浮木（制作人）", "FLOATING_LOG",
     ROOT / "art_source/scene/floating_log/log_01_cut.png", "120×480 / 保留",
     "制作人素材；只补接触影/水线"),
    ("rock", "礁石（制作人）", "SURFACE_ROCK",
     ROOT / "art_source/scene/stone_obstacles/rock_01_cut.png", "320×192 / 保留",
     "制作人素材；只补接触影/水线"),
]

CELL_W, CELL_H = 520, 560
COLS = 3
MARGIN = 40
HEADER = 150
FOOTER = 140
FONT_PATHS = [r"C:\Windows\Fonts\msyh.ttc", r"C:\Windows\Fonts\msyhbd.ttc",
              r"C:\Windows\Fonts\simhei.ttf"]


def font(size: int) -> ImageFont.FreeTypeFont:
    for p in FONT_PATHS:
        if Path(p).exists():
            try:
                return ImageFont.truetype(p, size)
            except OSError:
                pass
    return ImageFont.load_default()


def load_cut(path: Path, box: tuple[int, int]) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    # 生成图是白底：先去掉接近纯白的边，再按 alpha/白边裁切。
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if r > 244 and g > 244 and b > 244:
                px[x, y] = (r, g, b, 0)
    bbox = im.split()[3].getbbox()
    if bbox:
        im = im.crop(bbox)
    im.thumbnail(box, Image.Resampling.LANCZOS)
    return im


def main() -> int:
    rows = (len(ITEMS) + COLS - 1) // COLS
    W = MARGIN * 2 + COLS * CELL_W
    H = HEADER + rows * CELL_H + FOOTER
    sheet = Image.new("RGB", (W, H), (246, 241, 230))
    d = ImageDraw.Draw(sheet)
    ink = (52, 44, 36)
    muted = (96, 86, 74)
    accent = (176, 96, 44)

    d.text((MARGIN, 34), "TURBBIT BRO! · 障碍替换底稿 / OBSTACLE BASE SHEET",
           font=font(34), fill=ink)
    d.text((MARGIN, 82),
           "给画师：这些只是造型/配色/比例底稿——请重画粗墨线、清边、补 12fps 状态帧；白底不是最终透明资源。",
           font=font(20), fill=muted)
    d.text((MARGIN, 112),
           "画布 1600×900 逻辑；按 2× 交付（表中尺寸）；轴心在水线/接触点；视觉外扩 ≤20%，不得挡死安全窗口。",
           font=font(18), fill=accent)

    manifest = {"sheet": str(OUT), "items": []}
    for i, (key, cn, kind, path, size_txt, note) in enumerate(ITEMS):
        col = i % COLS
        row = i // COLS
        x0 = MARGIN + col * CELL_W
        y0 = HEADER + row * CELL_H
        card = (x0 + 12, y0 + 10, x0 + CELL_W - 12, y0 + CELL_H - 16)
        d.rounded_rectangle(card, radius=14, fill=(255, 252, 244),
                            outline=(214, 198, 172), width=2)
        img_box = (CELL_W - 60, 400)
        if path.exists():
            im = load_cut(path, img_box)
            px = x0 + CELL_W // 2 - im.width // 2
            py = y0 + 26 + (img_box[1] - im.height) // 2
            sheet.paste(im, (px, py), im)
            status = "AI 底稿（制作人已选定 S2/K5）" if key in (
                "seagull", "shark") else ("AI 底稿" if key in (
                "octopus_tentacle", "crab_claw", "pufferfish", "clam",
                "whale_tail") else "制作人素材")
        else:
            status = "缺少文件：%s" % path.name
            d.text((x0 + 40, y0 + 190), status, font=font(18), fill=(190, 60, 50))
        ty = y0 + 444
        d.text((x0 + 30, ty), "%s  %s" % (cn, kind), font=font(24), fill=ink)
        d.text((x0 + 30, ty + 36), "2× 尺寸：%s" % size_txt,
               font=font(18), fill=muted)
        d.text((x0 + 30, ty + 62), note, font=font(17), fill=muted)
        d.text((x0 + 30, ty + 88), status, font=font(16), fill=accent)
        manifest["items"].append({
            "key": key, "name_cn": cn, "replaces": kind,
            "source": str(path.relative_to(ROOT)) if path.exists() else "",
            "size_2x": size_txt, "note": note, "status": status,
            "cell": [x0, y0, CELL_W, CELL_H],
        })

    fy = H - FOOTER + 26
    d.line((MARGIN, fy - 14, W - MARGIN, fy - 14), fill=(214, 198, 172), width=2)
    d.text((MARGIN, fy),
           "优先级：角色序列帧（兔子/乌龟走路、跳跃、落壳、下潜、跃起、受击）> 撞击/水花特效 > 本文障碍底稿。",
           font=font(19), fill=ink)
    d.text((MARGIN, fy + 36),
           "交付：PNG RGBA / PSD 分层；阴影单独一层；同动作同轴心同朝向；左右无缝附 3 张并排测试。",
           font=font(18), fill=muted)
    d.text((MARGIN, fy + 66),
           "判据：水线 y=300；巡航壳面 334；反下潜段 368–418。障碍视觉不得让玩家误判安全区。",
           font=font(18), fill=muted)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2),
                        encoding="utf-8")
    print("SHEET", OUT, sheet.size, "items", len(ITEMS))
    missing = [it[0] for it in ITEMS if not it[3].exists()]
    print("MISSING", missing)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
