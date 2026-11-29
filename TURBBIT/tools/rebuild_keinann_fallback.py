"""重建荆南圆体的「补字」小字体（2026-11-28）。

背景：游戏主字体是 **JP 圆体**的子集（`KeinannMaruPOP-Turbbit.ttf`），
它缺「问 / 质 / 饭团 / 诶 / 闻 / 饿 / 办」等字，缺的字会掉到思源上，
字形明显不是同一套。

做法：从制作人的完整字体包（D:\Downloads 里的 zip）取 **けいなんポップ体.ttf**
（20,550 字，同一设计师的非圆体），只切“主字体缺的那批字”，
存成 `assets/fonts/KeinannPOP-fallback.ttf`，挂在 fallback 链第一位：
    JP 圆体子集 → 荆南 pop 补字 → 思源

用法：python tools/rebuild_keinann_fallback.py
"""
import io
import os
import re
import subprocess
import sys
import zipfile

from fontTools.ttLib import TTFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIP = r"D:\Downloads\荆南圆体(けいなん丸ポップ体)_猫啃网.zip"
SRC_IN_ZIP = "荆南圆体(けいなん丸ポップ体)/けいなんポップ体.ttf"
MAIN = os.path.join(ROOT, "assets", "fonts", "KeinannMaruPOP-Turbbit.ttf")
OUT = os.path.join(ROOT, "assets", "fonts", "KeinannPOP-fallback.ttf")
TMP = os.path.join(ROOT, "_keinann_src.ttf")


def displayed_chars() -> set:
    out = set()
    s = io.open(os.path.join(ROOT, "scripts", "autoload", "locale.gd"),
                encoding="utf-8").read()
    for _k, v in re.findall(r'"(zh|en)"\s*:\s*"([^"]*)"', s):
        out |= set(v)
    for root, dirs, fn in os.walk(os.path.join(ROOT, "scripts")):
        for f in fn:
            if f.endswith(".gd"):
                out |= set(ch for ch in io.open(os.path.join(root, f),
                                                encoding="utf-8",
                                                errors="ignore").read()
                           if ord(ch) > 0x2000)
    return {ch for ch in out if ord(ch) >= 0x20}


def cmap_of(path: str) -> set:
    f = TTFont(path, fontNumber=0)
    c = set()
    for t in f["cmap"].tables:
        c |= set(t.cmap.keys())
    return c


def main() -> int:
    if not os.path.exists(ZIP):
        print("找不到完整字体包:", ZIP)
        return 1
    z = zipfile.ZipFile(ZIP)
    with open(TMP, "wb") as fh:
        fh.write(z.read(SRC_IN_ZIP))
    have = cmap_of(MAIN)
    want = displayed_chars()
    miss = sorted(ch for ch in want if ord(ch) not in have)
    full = cmap_of(TMP)
    cover = [ch for ch in miss if ord(ch) in full]
    print("主字体缺 %d 字，pop 字体能补 %d 字" % (len(miss), len(cover)))
    left = [ch for ch in miss if ord(ch) not in full]
    if left:
        print("pop 也缺（这些继续用思源）:", "".join(left)[:60])
    txt = os.path.join(ROOT, "_keinann_chars.txt")
    io.open(txt, "w", encoding="utf-8").write("".join(cover))
    rc = subprocess.call([sys.executable, "-m", "fontTools.subset", TMP,
                          "--text-file=" + txt, "--output-file=" + OUT,
                          "--layout-features=*", "--glyph-names",
                          "--notdef-glyph", "--notdef-outline",
                          "--recommended-glyphs", "--name-IDs=*"])
    os.remove(TMP)
    os.remove(txt)
    if rc != 0:
        print("subset 失败", rc)
        return rc
    print("输出", OUT, os.path.getsize(OUT), "bytes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
