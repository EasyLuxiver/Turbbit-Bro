# -*- coding: utf-8 -*-
"""把 turtle_leap.wav 里的“嘿”从低频轰隆（听着像鲨鱼）里分离出来。

做法：一阶高通（fc=150 Hz，两遍）+ 裁剪 + 10 ms 淡入淡出 + 峰值归一。
输出三个候选，供制作人试听挑选：
  hey_a_whole.wav  整段高通（保留 0.64 s 的长度）
  hey_b_trim.wav   只保留 0.10-0.26 s 的人声段
  hey_c_trim_hp.wav 0.10-0.30 s 再高通
"""
import wave, array, math, os

SRC = 'assets/audio/turtle_leap.wav'
OUT_DIR = 'deliver/hey_extract_2026-11-30'
os.makedirs(OUT_DIR, exist_ok=True)

w = wave.open(SRC, 'rb')
ch, sr, n, sw = w.getnchannels(), w.getframerate(), w.getnframes(), w.getsampwidth()
a = array.array('h')
a.frombytes(w.readframes(n))
L = a[0::2] if ch == 2 else a
samples = [float(x) for x in L]


def highpass(src, fc=150.0, passes=2):
    dt = 1.0 / sr
    rc = 1.0 / (2.0 * math.pi * fc)
    alpha = rc / (rc + dt)
    out = list(src)
    for _ in range(passes):
        y = [0.0] * len(out)
        prev_x = out[0]
        prev_y = 0.0
        for i, x in enumerate(out):
            prev_y = alpha * (prev_y + x - prev_x)
            prev_x = x
            y[i] = prev_y
        out = y
    return out


def trim_fade(src, t0, t1, fade=0.012):
    s = int(t0 * sr)
    e = int(t1 * sr)
    seg = src[s:e]
    f = int(fade * sr)
    for i in range(min(f, len(seg))):
        k = float(i) / f
        seg[i] *= k
        seg[-1 - i] *= k
    return seg


def normalize(src, peak=0.9 * 32767.0):
    m = max(abs(x) for x in src) or 1.0
    return [x * peak / m for x in src]


def save(path, data):
    out = array.array('h', [max(-32767, min(32767, int(x))) for x in data])
    # 单声道按双声道写回，和原文件一致
    inter = array.array('h')
    for v in out:
        inter.append(v)
        inter.append(v)
    w2 = wave.open(path, 'wb')
    w2.setnchannels(2)
    w2.setsampwidth(2)
    w2.setframerate(sr)
    w2.writeframes(inter.tobytes())
    w2.close()
    print(path, '%.2fs' % (len(out) / sr))


def low_rms(data, t0, t1):
    win = max(2, int(sr / 150))
    s = int(t0 * sr) // win
    e = max(s + 1, int(t1 * sr) // win)
    seg = [sum(data[i * win:(i + 1) * win]) / win for i in range(s, e)]
    return math.sqrt(sum(x * x for x in seg) / max(1, len(seg))) / 32768.0


whole = normalize(highpass(samples))
save(os.path.join(OUT_DIR, 'hey_a_whole.wav'), whole)

trim = normalize(trim_fade(highpass(samples), 0.10, 0.26))
save(os.path.join(OUT_DIR, 'hey_b_trim.wav'), trim)

trim2 = normalize(trim_fade(highpass(samples), 0.10, 0.30))
save(os.path.join(OUT_DIR, 'hey_c_trim_hp.wav'), trim2)

for name, data in [('原文件', samples), ('A 整段高通', whole)]:
    print(name, '低频能量 0.24-0.50:', round(low_rms(data, 0.24, 0.50), 4),
          ' 0.12-0.20:', round(low_rms(data, 0.12, 0.20), 4))
