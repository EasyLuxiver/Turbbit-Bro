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

rep("Color(1.05, 1.09, 1.13), Color(1.13, 1.00, 0.92), w)",
    "Color(1.05, 1.09, 1.13), Color(1.10, 1.01, 0.96), w)", "actor-soft")
rep("		Color(0.03, 0.10, 0.13), Color(0.16, 0.08, 0.13), w)",
    "		Color(0.03, 0.10, 0.13), Color(0.12, 0.05, 0.10), w)", "shadow-z3")
rep("				Color(_shadow_rgb.r, _shadow_rgb.g, _shadow_rgb.b, 0.17 * k))",
    "				Color(_shadow_rgb.r, _shadow_rgb.g, _shadow_rgb.b, 0.24 * k))", "shadow-alpha")
rep("		var a := (0.24 + 0.20 * sin(tw)) * sun_a",
    "		var a := (0.30 + 0.24 * sin(tw)) * sun_a", "glint-a")
rep("		draw_set_transform(Vector2(gx, gy), 0.0, Vector2(2.4, 1.0))\n		draw_circle(Vector2.ZERO, 2.4, Color(1.0, 0.95, 0.74, a))",
    "		draw_set_transform(Vector2(gx, gy), 0.0, Vector2(3.4, 1.0))\n		draw_circle(Vector2.ZERO, 3.6, Color(1.0, 0.97, 0.86, a))", "glint-size")

io.open(P, "w", encoding="utf-8").write(s)
print("TUNED2")
