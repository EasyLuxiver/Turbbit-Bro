# -*- coding: utf-8 -*-
"""把撞击类音效统一成“卡通柔和”版：
- 统一长度 0.30 s；
- 12 ms 圆滑起音（不是硬切）；
- 最后 0.14 s 余弦衰减到 0（不戛然而止）；
- 轻微低通去刺耳（卡通感）；
- 统一峰值 0.85。
原文件先备份到 _attic/2026-11-30/audio-impact-orig/（已存在的备份不覆盖）。
"""
import wave, array, math, os, shutil

SRC = 'assets/audio'
BACKUP = '_attic/2026-11-30/audio-impact-orig'
os.makedirs(BACKUP, exist_ok=True)

IDS = ["clam_hit", "wall_hit", "log_hit", "buoy_hit", "puffer_hit", "gull_hit",
       "hit_hard", "shark_hit", "turtle_bonk", "hit_soft_01", "hit_soft_02",
       "rabbit_land"]

OUT_LEN = 0.30
ATTACK = 0.012
DECAY = 0.14
LP_FC = 5000.0


def read(p):
    w = wave.open(p, 'rb')
    ch, sr, n = w.getnchannels(), w.getframerate(), w.getnframes()
    a = array.array('h'); a.frombytes(w.readframes(n))
    return a, ch, sr


def write(p, data, sr, ch):
    buf = array.array('h')
    for v in data:
        x = max(-32767, min(32767, int(v)))
        buf.append(x)
        if ch == 2:
            buf.append(x)
    w = wave.open(p, 'wb')
    w.setnchannels(ch)
    w.setsampwidth(2)
    w.setframerate(sr)
    w.writeframes(buf.tobytes())
    w.close()


def lowpass(x, sr, fc, passes=2):
    dt = 1.0 / sr
    rc = 1.0 / (2.0 * math.pi * fc)
    alpha = dt / (rc + dt)
    out = list(x)
    for _ in range(passes):
        y = [0.0] * len(out)
        prev = out[0]
        for i, v in enumerate(out):
            prev = prev + alpha * (v - prev)
            y[i] = prev
        out = y
    return out


def cartoon(src, sr, focus=None):
    # 单声道化
    x = list(src)
    # 找冲击点：整段或指定区间里的峰值
    if focus:
        s, e = int(focus[0] * sr), int(focus[1] * sr)
    else:
        s, e = 0, len(x)
    peak_i = max(range(s, min(e, len(x))), key=lambda i: abs(x[i]))
    start = max(0, peak_i - int(0.02 * sr))
    n = int(OUT_LEN * sr)
    seg = x[start:start + n]
    if len(seg) < n:
        seg = seg + [0.0] * (n - len(seg))
    # 轻微低通去刺耳
    seg = lowpass(seg, sr, LP_FC, 2)
    # 圆滑起音
    ai = int(ATTACK * sr)
    for i in range(min(ai, n)):
        k = 0.5 - 0.5 * math.cos(math.pi * i / max(ai - 1, 1))
        seg[i] *= k
    # 尾部余弦衰减到 0（从 n-DECAY 开始）
    di = int(DECAY * sr)
    ds = n - di
    for i in range(di):
        k = 0.5 + 0.5 * math.cos(math.pi * i / max(di - 1, 1))
        seg[ds + i] *= k
    # 归一化
    m = max(abs(v) for v in seg) or 1.0
    g = (0.85 * 32767.0) / m
    return [v * g for v in seg]


FOCUS = {"hit_hard": (0.28, 0.42)}
for sid in IDS:
    p = os.path.join(SRC, sid + '.wav')
    if not os.path.exists(p):
        print('missing', sid); continue
    bak = os.path.join(BACKUP, sid + '.wav')
    if not os.path.exists(bak):
        shutil.copyfile(p, bak)
    else:
        # 备份是原始文件：每次都从原始文件开始处理，避免二次处理叠加。
        shutil.copyfile(bak, p)
    a, ch, sr = read(p)
    # 统一按单声道处理；写回时按原声道数复制
    mono = list(a[0::2]) if ch == 2 else list(a)
    out = cartoon(mono, sr, FOCUS.get(sid))
    write(p, out, sr, ch)
    imp = p + '.import'
    if os.path.exists(imp):
        os.remove(imp)
    print("%-12s -> %.2fs" % (sid, len(out) / sr))
