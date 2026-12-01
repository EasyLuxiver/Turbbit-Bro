# -*- coding: utf-8 -*-
"""撞击类音效体检：时长、起音、衰减、亮度（过零率），找出“不像撞击”的。"""
import wave, array, math, os

FILES = [
    ("clam_hit", "撞河蚌"),
    ("wall_hit", "撞墙"),
    ("log_hit", "撞浮木"),
    ("buoy_hit", "撞浮标"),
    ("puffer_hit", "撞河豚"),
    ("gull_hit", "撞海鸥"),
    ("hit_hard", "河豚群重击"),
    ("shark_hit", "鲨鱼咬"),
    ("turtle_bonk", "乌龟撞晕"),
    ("hit_soft_01", "轻撞一"),
    ("hit_soft_02", "轻撞二"),
    ("catch", "接住兔子"),
    ("rabbit_land", "落壳闷响"),
    ("splash_small", "小水花"),
    ("glass_break", "药水摔碎"),
]

def load(p):
    w = wave.open(p, 'rb')
    ch, sr, n = w.getnchannels(), w.getframerate(), w.getnframes()
    a = array.array('h'); a.frombytes(w.readframes(n))
    L = a[0::2] if ch == 2 else a
    return [float(x) for x in L], sr

def metrics(path):
    x, sr = load(path)
    peak = max(abs(v) for v in x) or 1.0
    win = max(2, int(sr * 0.005))
    env = []
    for i in range(0, len(x) - win, win):
        seg = x[i:i + win]
        env.append(max(abs(v) for v in seg) / peak)
    # 起音：从开始到第一个 >=0.9 峰值的时间
    attack = next((i * 0.005 for i, v in enumerate(env) if v >= 0.9), len(env) * 0.005)
    # 衰减到峰值 10% 的时间
    decay = len(env) * 0.005
    for i, v in enumerate(env):
        if v >= 0.9:
            for j in range(i, len(env)):
                if env[j] < 0.1:
                    decay = (j - i) * 0.005
                    break
            break
    # 过零率（亮度代理）
    z = sum(1 for i in range(1, len(x)) if (x[i] >= 0) != (x[i - 1] >= 0)) / len(x)
    # 后半段能量比（尾部拖尾）
    half = len(x) // 2
    e1 = math.sqrt(sum(v * v for v in x[:half]) / max(1, half))
    e2 = math.sqrt(sum(v * v for v in x[half:]) / max(1, len(x) - half))
    tail = e2 / e1 if e1 > 1 else 0
    return len(x) / sr, attack, decay, z, tail

print("%-12s %-8s %6s %7s %7s %6s %6s" % ("事件", "中文", "时长", "起音s", "衰减s", "过零率", "尾/头"))
for sid, cn in FILES:
    p = 'assets/audio/%s.wav' % sid
    if not os.path.exists(p):
        print(sid, 'MISSING')
        continue
    dur, attack, decay, z, tail = metrics(p)
    print("%-12s %-8s %6.2f %7.3f %7.3f %6.3f %6.2f" % (sid, cn, dur, attack, decay, z, tail))
