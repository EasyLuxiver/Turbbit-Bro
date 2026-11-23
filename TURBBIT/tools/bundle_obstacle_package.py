# -*- coding: utf-8 -*-
"""Bundle the sheet + runtime map + separate obstacle images into one folder and zip."""
from __future__ import annotations

import json
import shutil
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SHEETS = ROOT / "art_source/sheets"
SRC = SHEETS / "obstacles_in_use"
PKG = SHEETS / "OBSTACLE-PACKAGE-2026-11-22"
ZIP = SHEETS / "OBSTACLE-PACKAGE-2026-11-22.zip"

SHEET = SHEETS / "ALL-OBSTACLES-2026-11-22.png"
MAP = SHEETS / "ALL-OBSTACLES-RUNTIME-MAP-2026-11-22.png"

ASCII_NAMES = {
    "A": "A_octopus_tentacle.png",
    "B": "B_pufferfish.png",
    "C": "C_crab_claw.png",
    "D": "D_clam.png",
    "E": "E_seagull_S2.png",
    "F": "F_shark_K5.png",
}


def main() -> int:
    if PKG.exists():
        shutil.rmtree(PKG)
    (PKG / "obstacles").mkdir(parents=True)
    shutil.copy2(SHEET, PKG / "SHEET_ALL-OBSTACLES.png")
    shutil.copy2(MAP, PKG / "SHEET_RUNTIME-MAP.png")
    for p in sorted(SRC.glob("*.png")):
        code = p.name[:1]
        name = ASCII_NAMES.get(code, p.name)
        shutil.copy2(p, PKG / "obstacles" / name)
    if (SRC / "manifest.json").exists():
        shutil.copy2(SRC / "manifest.json", PKG / "manifest.json")

    (PKG / "README.md").write_text(
        "# TURBBIT 障碍替换包（2026-11-22）\n\n"
        "包含：\n"
        "- `SHEET_ALL-OBSTACLES.png`：A–F 六条替换行总表\n"
        "- `SHEET_RUNTIME-MAP.png`：游戏内 13 个 kind|identity 逐条对照\n"
        "- `obstacles/`：A–F 分开的单图（PNG）\n\n"
        "A 章鱼触手（HIGH_WALL 全区域）— `obstacles/A_octopus_tentacle.png`\n"
        "B 河豚（SURFACE_ROCK 全身份）— `obstacles/B_pufferfish.png`\n"
        "C 螃蟹钳（LOW_BEAM 全区域）— `obstacles/C_crab_claw.png`\n"
        "D 巨蚌（DIVE_GATE；Z2 船闸可保留）— `obstacles/D_clam.png`\n"
        "E 海鸥 S2（LOW_BIRD，含货网身份）— `obstacles/E_seagull_S2.png`\n"
        "F 虎鲨 K5（SHARK；Z2 鳗鱼暂保留/复用）— `obstacles/F_shark_K5.png`\n\n"
        "浮木不替换。鲸尾已按制作人决定撤销。\n",
        encoding="utf-8")

    with zipfile.ZipFile(ZIP, "w", zipfile.ZIP_DEFLATED) as z:
        for p in sorted(PKG.rglob("*")):
            if p.is_file():
                z.write(p, p.relative_to(SHEETS).as_posix())

    files = sorted(p.relative_to(PKG).as_posix() for p in PKG.rglob("*")
                   if p.is_file())
    print("PKG", PKG)
    print("ZIP", ZIP, ZIP.stat().st_size)
    print("FILES", json.dumps(files, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
