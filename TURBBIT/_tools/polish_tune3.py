import io, sys
P = r"scripts/race.gd"
s = io.open(P, encoding="utf-8").read()
def rep(old, new, tag):
    global s
    if s.count(old) == 0:
        print("MISS", tag); sys.exit(1)
    s = s.replace(old, new, 1); print("ok", tag)
rep("		var spread := 90.0 + (gy - 468.0) * 0.85", "		var spread := 70.0 + (gy - 468.0) * 0.55", "spread")
rep("		var a := (0.30 + 0.24 * sin(tw)) * sun_a", "		var a := (0.38 + 0.26 * sin(tw)) * sun_a", "alpha")
rep("	for i in 14:\n		var gy := 468.0", "	for i in 18:\n		var gy := 468.0", "count")
io.open(P, "w", encoding="utf-8").write(s)
print("TUNED3")
