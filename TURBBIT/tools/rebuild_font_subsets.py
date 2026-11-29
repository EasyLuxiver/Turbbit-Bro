"""重建游戏内的思源（Noto Sans SC）子集字体（2026-11-26）。

为什么需要：`NotoSansSC-Turbbit.otf` 是子集，只含“生成那一刻”的文案字符。
之后新加的台词（饭团教学「闻/饭/团/香/饿/诶」、还有其他新词）不在里面，
Web 端没有系统字体回退，就会显示豆腐块（= 乱码）。

做法：把当前所有会显示的字符取并集，重新从系统里的完整思源切一份子集。
来源：
  - scripts/autoload/locale.gd 里所有 "zh"/"en" 文案
  - tools/font_chars.txt（历史累积字符表）
  - 现有子集里已有的全部字符（只增不减）
输出：assets/fonts/NotoSansSC-Turbbit.otf（同名覆盖）
用法：python tools/rebuild_font_subsets.py
"""
import io
import os
import re
import subprocess
import sys

from fontTools.ttLib import TTFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_CANDIDATES = [
    r"C:\Windows\Fonts\Noto Sans SC (TrueType).otf",
    r"C:\Windows\Fonts\NotoSansSC-VF.ttf",
]
OUT = os.path.join(ROOT, "assets", "fonts", "NotoSansSC-Turbbit.otf")


def chars_from_locale() -> set:
    s = io.open(os.path.join(ROOT, "scripts", "autoload", "locale.gd"),
                encoding="utf-8").read()
    out = set()
    for _k, v in re.findall(r'"(zh|en)"\s*:\s*"([^"]*)"', s):
        out |= set(v)
    # 脚本里硬编码、直接画出来的中文（对话框/提示等）
    for sub in ["scripts", os.path.join("scripts", "ui"), os.path.join("scripts", "test")]:
        d = os.path.join(ROOT, sub)
        if not os.path.isdir(d):
            continue
        for fn in os.listdir(d):
            if not fn.endswith(".gd"):
                continue
            try:
                txt = io.open(os.path.join(d, fn), encoding="utf-8").read()
            except Exception:
                continue
            out |= set(ch for ch in txt if ord(ch) > 0x2000)
    return out


def chars_from_file(path: str) -> set:
    if not os.path.exists(path):
        return set()
    return set(io.open(path, encoding="utf-8").read())


def chars_of_font(path: str) -> set:
    f = TTFont(path, fontNumber=0)
    cmap = set()
    for t in f["cmap"].tables:
        cmap |= set(t.cmap.keys())
    return set(chr(c) for c in cmap)


def main() -> int:
    src = next((p for p in SRC_CANDIDATES if os.path.exists(p)), None)
    if src is None:
        print("完整思源不可用：请先安装 Noto Sans SC，或把字体放到 assets/fonts/")
        return 1
    want = set(ch for ch in chars_from_locale() if ord(ch) >= 0x20)
    want |= chars_from_file(os.path.join(ROOT, "tools", "font_chars.txt"))
    if os.path.exists(OUT):
        want |= chars_of_font(OUT)
    # 常用 ASCII / 标点兜底
    want |= set(" 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
                ".,:;!?()[]{}<>+-*/%=@#&\"'`~|\\^_")
    text = "".join(sorted(want))
    tmp = os.path.join(ROOT, "_font_text.txt")
    io.open(tmp, "w", encoding="utf-8").write(text)
    cmd = [sys.executable, "-m", "fontTools.subset", src,
           "--text-file=" + tmp, "--output-file=" + OUT,
           "--layout-features=*", "--glyph-names", "--symbol-cmap",
           "--legacy-cmap", "--notdef-glyph", "--notdef-outline",
           "--recommended-glyphs", "--name-IDs=*", "--name-legacy",
           "--name-languages=*"]
    print("subsetting", os.path.basename(src), "->", os.path.basename(OUT))
    rc = subprocess.call(cmd)
    os.remove(tmp)
    if rc != 0:
        print("pyftsubset 失败", rc)
        return rc
    f = TTFont(OUT, fontNumber=0)
    cmap = set()
    for t in f["cmap"].tables:
        cmap |= set(t.cmap.keys())
    miss = sorted(ch for ch in want if ord(ch) not in cmap)
    print("output glyphs", len(cmap), "missing", len(miss))
    if miss:
        print("STILL MISSING:", "".join(miss)[:80])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
