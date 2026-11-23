import io, sys
P = r"scripts/race.gd"
s = io.open(P, encoding="utf-8").read()
def rep(old, new, tag):
    global s
    if s.count(old) == 0:
        print("MISS", tag); sys.exit(1)
    s = s.replace(old, new, 1); print("ok", tag)
rep("\t_v2_sun_glints(cam_x, pal)\n", "", "remove-early")
rep("\t_draw_intro_dock()\n\t_draw_contact_shadows()\n",
    "\t_v2_sun_glints(cam_x, _v2_palette(cam_x))\n\t_draw_intro_dock()\n\t_draw_contact_shadows()\n", "glints-late")
io.open(P, "w", encoding="utf-8").write(s)
print("MOVED")
