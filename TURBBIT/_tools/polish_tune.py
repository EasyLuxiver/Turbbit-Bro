# -*- coding: utf-8 -*-
import io, sys
P = r"D:\GAMESTUDIO\TURBBIT\scripts\race.gd"
s = io.open(P, encoding="utf-8").read()

def rep(old, new, tag):
    global s
    if s.count(old) == 0:
        print("MISS:", tag); sys.exit(1)
    s = s.replace(old, new, 1)
    print("ok:", tag)

# 暗角从 0.20 降到 0.13：亮场景下 0.20 会像照片滤镜
rep("uniform float vig_strength = 0.20;", "uniform float vig_strength = 0.13;", "vig")
# Z3 角色染色回调，别把皮肤烤成橙色
rep("Color(1.05, 1.09, 1.13), Color(1.15, 0.97, 0.89), w)",
    "Color(1.05, 1.09, 1.13), Color(1.13, 1.00, 0.92), w)", "actor-z3")
# 落日闪点：数量 14、亮度提一档
rep("	for i in 12:\n		var gy := 468.0", "	for i in 14:\n		var gy := 468.0", "glint-count")
rep("		var a := (0.18 + 0.16 * sin(tw)) * sun_a", "		var a := (0.24 + 0.20 * sin(tw)) * sun_a", "glint-alpha")

io.open(P, "w", encoding="utf-8").write(s)
print("TUNED")
