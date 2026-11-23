# -*- coding: utf-8 -*-
"""Complete obstacle package: every in-game kind|identity except floating logs.

The 12 identities come from LevelData.groups() (resolved build_group identity):
  DIVE_GATE reef_arch / sluice_gate
  HIGH_WALL high_wall
  LOW_BEAM dock_beam
  LOW_BIRD diving_gull / cargo_net
  SHARK reef_shark / canal_eel
  SURFACE_ROCK buoy / drift_crate / mooring_pontoon / sea_rock
FLOATING_LOG is intentionally excluded (producer-supplied, per 2026-11-22).

Outputs:
  art_source/sheets/obstacles_in_use/*.png
  art_source/sheets/ALL-OBSTACLES-2026-11-22.png
  art_source/sheets/obstacles_in_use/README.md + manifest.json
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

# (kind, identity, copy_name, source, status, note)
ITEMS = [
    ("LOW_BIRD", "diving_gull", "01_LOW_BIRD_diving_gull_S2.png",
     GEN / "obstacle_seagull_v2.png", "选定底稿 S2",
     "程序绘制海鸥；判定 200/40/120 + 俯冲带 96/104"),
    ("LOW_BIRD", "cargo_net", "02_LOW_BIRD_cargo_net.png",
     GEN / "obstacle_cargo_net.png", "替换底稿",
     "程序绘制货网；判定带同上，网底压兔子层"),
    ("LOW_BEAM", "dock_beam", "03_LOW_BEAM_dock_beam_crab.png",
     GEN / "obstacle_crab_claw.png", "替换底稿",
     "程序木梁 + 蟹贴图；判定 140/100/170 + 反下潜 368/50"),
    ("SHARK", "reef_shark", "04_SHARK_reef_shark_K5.png",
     GEN / "obstacle_shark_v5.png", "选定底稿 K5",
     "程序绘制礁鲨；判定 254/192/70，跃起躲"),
    ("SHARK", "canal_eel", "05_SHARK_canal_eel.png",
     GEN / "obstacle_canal_eel.png", "替换底稿",
     "程序绘制水渠鳗鱼；判定同上，Z2 身份"),
    ("DIVE_GATE", "reef_arch", "06_DIVE_GATE_reef_arch_clam.png",
     GEN / "clam.png", "贴图在用",
     "巨蚌贴图；判定 170/180/180，下潜"),
    ("DIVE_GATE", "sluice_gate", "07_DIVE_GATE_sluice_gate.png",
     GEN / "obstacle_sluice_gate.png", "替换底稿",
     "程序绘制木船闸；判定同上，Z2 身份"),
    ("HIGH_WALL", "high_wall", "08_HIGH_WALL_tentacle.png",
     GEN / "poison_tentacle.png", "贴图在用",
     "触手墙身；判定 236/250/30；墙楣 86/16/30 用毒气泡"),
    ("SURFACE_ROCK", "buoy", "09_SURFACE_ROCK_buoy.png",
     GEN / "obstacle_buoy.png", "替换底稿",
     "程序绘制系泊浮标；判定 220/42/120"),
    ("SURFACE_ROCK", "drift_crate", "10_SURFACE_ROCK_drift_crate.png",
     GEN / "obstacle_drift_crate.png", "替换底稿",
     "程序绘制漂流货箱；判定同上，随浪起伏"),
    ("SURFACE_ROCK", "mooring_pontoon", "11_SURFACE_ROCK_mooring_pontoon.png",
     GEN / "obstacle_mooring_pontoon.png", "替换底稿",
     "程序绘制系泊浮台；判定同上，Z2 身份"),
    ("SURFACE_ROCK", "sea_rock", "12_SURFACE_ROCK_sea_rock_puffer.png",
     GEN / "pufferfish.png", "贴图在用",
     "河豚贴图；判定 220/42/120，乌龟从下方过"),
]

EXCLUDED = [
    ("FLOATING_LOG", "drift_log",
     "制作人浮木（log_01..04_cut.png）：按你的要求不列入替换包 / 不重画。"),
    ("HIGH_WALL 墙楣", "poison_bubble",
     "同一组高墙的上段；贴图 poison_bubble.png 已在用，见 08 备注。"),
    ("state_net", "—",
     "当前正式关卡没有出现；只有旧绘制函数 _draw_state_net。"),
]

COLS = 4
CELL_W, CELL_H = 400, 440
MARGIN = 34
HEADER = 158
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


def load_vis(path: Path, box=(340, 300)) -> Image.Image | None:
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
    manifest = {"package": str(PKG), "items": [], "excluded": []}
    for kind, ident, copy_name, src, status, note in ITEMS:
        if not src.exists():
            print("MISSING", kind, ident, src)
            continue
        dst = PKG / copy_name
        shutil.copy2(src, dst)
        manifest["items"].append({
            "kind": kind, "identity": ident, "status": status,
            "file": str(dst.relative_to(ROOT)),
            "source": str(src.relative_to(ROOT)), "note": note,
        })
    for a, b, note in EXCLUDED:
        manifest["excluded"].append({"item": "%s|%s" % (a, b), "note": note})

    rows = (len(ITEMS) + COLS - 1) // COLS
    W = MARGIN * 2 + COLS * CELL_W
    H = HEADER + rows * CELL_H + FOOTER
    sheet = Image.new("RGB", (W, H), (246, 241, 230))
    d = ImageDraw.Draw(sheet)
    ink, muted, accent = (52, 44, 36), (96, 86, 74), (176, 96, 44)
    d.text((MARGIN, 28),
           "TURBBIT BRO! · 游戏内全部障碍 / ALL IN-GAME OBSTACLES",
           font=font(31), fill=ink)
    d.text((MARGIN, 74),
           "按 LevelData.groups() 的真实身份列全（不含浮木）：12 种。"
           "“贴图在用”=当前 race 直接绘制；“替换底稿”=目前程序绘制，这是给它补的底稿。",
           font=font(18), fill=muted)
    d.text((MARGIN, 102),
           "S2 / K5 是制作人已选定的海鸥/鲨鱼。白底生成图需画师重画粗墨线、清边、补 12fps 状态帧。",
           font=font(18), fill=accent)

    for i, (kind, ident, copy_name, src, status, note) in enumerate(ITEMS):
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
                             y0 + 20 + (300 - im.height) // 2), im)
        d.text((x0 + 18, y0 + 326), "%s | %s" % (kind, ident),
               font=font(19), fill=ink)
        d.text((x0 + 18, y0 + 354), note, font=font(15), fill=muted)
        d.text((x0 + 18, y0 + 382), status, font=font(15),
               fill=(196, 132, 40) if chosen else accent)
        d.text((x0 + 18, y0 + 406), copy_name, font=font(12), fill=muted)

    fy = H - FOOTER + 12
    d.line((MARGIN, fy, W - MARGIN, fy), fill=(214, 198, 172), width=2)
    for i, (a, b, note) in enumerate(EXCLUDED):
        d.text((MARGIN, fy + 14 + i * 26), "%s|%s：%s" % (a, b, note),
               font=font(15), fill=muted)

    sheet.save(OUT)
    (PKG / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    (PKG / "README.md").write_text(
        "# 游戏内全部障碍素材包（2026-11-22）\n\n"
        "来源：`LevelData.groups()` 解析后的真实 `kind|identity`（12 种，不含浮木）。\n\n"
        "## 清单\n\n"
        + "\n".join("- `%s` — %s | %s（%s）\n  - 源：`%s`"
                    % (it["file"], it["kind"], it["identity"], it["status"],
                       it["source"]) for it in manifest["items"])
        + "\n\n## 排除\n\n"
        + "\n".join("- %s：%s" % (e["item"], e["note"]) for e in manifest["excluded"])
        + "\n\n总览图：`../ALL-OBSTACLES-2026-11-22.png`\n",
        encoding="utf-8")
    print("PACKAGE", PKG, "items", len(manifest["items"]))
    print("SHEET", OUT, sheet.size)
    missing = [i for i in ITEMS if not i[3].exists()]
    print("MISSING", [i[0] + "|" + i[1] for i in missing])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
