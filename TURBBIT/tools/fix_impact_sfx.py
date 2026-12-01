# -*- coding: utf-8 -*-
"""撞击音效统一：把三条“不像撞击”的修成快起音 + 单次冲击。

- hit_hard（河豚群）：原来是“一下 + 静音 + 第二下”，取第二下重击并加 5 ms 起音。
- wall_hit（撞墙）：尾部 0.2 s 是静音，裁到 0.14 s。
- gull_hit（撞海鸥）：尾巴太长（鸟叫），裁到 0.20 s 并快速收尾。
原文件备份到 _attic/2026-11-30/audio-impact-orig/。
"""
import wave, array, math, os, shutil

SRC_DIR = 'assets/audio'
BACKUP = '_attic/2026-11-30/audio-impact-orig'
os.makedirs(BACKUP, exist_ok=True)


def load(path):
    w = wave.open(path, 'rb')
    ch, sr, n = w.getnchannels(), w.getframerate(), w.getnframes()
    a = array.array('h'); a.frombytes(w.readframes(n))
    return a, ch, sr, n


def save(path, L, R, sr, ch):
    inter = array.array('h')
    if ch == 1:
        for l in L:
            inter.append(max(-32767, min(32767, int(l))))
    else:
        for l, r in zip(L, R):
            inter.append(max(-32767, min(32767, int(l))))
            inter.append(max(-32767, min(32767, int(r))))
    w = wave.open(path, 'wb')
    w.setnchannels(ch)
    w.setsampwidth(2)
    w.setframerate(sr)
    w.writeframes(inter.tobytes())
    w.close()


def cut_fade(a, sr, ch, t0, t1, fade_in=0.005, fade_out=0.02, gain=1.0):
    if ch == 1:
        L = [float(x) for x in a]
        R = list(L)
    else:
        L = [float(x) for x in a[0::2]]
        R = [float(x) for x in a[1::2]]
    s, e = int(t0 * sr), min(int(t1 * sr), len(L))
    L2, R2 = L[s:e], R[s:e]
    fi, fo = int(fade_in * sr), int(fade_out * sr)
    for i in range(min(fi, len(L2))):
        k = float(i) / max(fi, 1)
        L2[i] *= k; R2[i] *= k
    for i in range(min(fo, len(L2))):
        k = float(i) / max(fo, 1)
        L2[-1 - i] *= k; R2[-1 - i] *= k
    peak = max(max(abs(v) for v in L2), max(abs(v) for v in R2)) or 1.0
    g = (0.9 * 32767.0) / peak * gain
    return [v * g for v in L2], [v * g for v in R2]


JOBS = [
    ("hit_hard", 0.30, 0.44, 0.005, 0.05),
    ("wall_hit", 0.00, 0.14, 0.002, 0.04),
    ("gull_hit", 0.00, 0.20, 0.002, 0.06),
]

for sid, t0, t1, fi, fo in JOBS:
    p = os.path.join(SRC_DIR, sid + '.wav')
    shutil.copyfile(p, os.path.join(BACKUP, sid + '.wav'))
    a, ch, sr, n = load(p)
    L, R = cut_fade(a, sr, ch, t0, t1, fi, fo)
    save(p, L, R, sr, ch)
    print("%-9s %.2fs -> %.2fs" % (sid, n / sr, len(L) / sr))
    imp = p + '.import'
    if os.path.exists(imp):
        os.remove(imp)
        print("   removed", imp)
