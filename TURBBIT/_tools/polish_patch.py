# -*- coding: utf-8 -*-
"""TURBBIT BRO 画面统一补丁（五条），每条由 POLISH 位掩码独立关闭。
1=角色环境光  2=太阳光晕+水面闪点  4=大气雾+云漂  8=影子环境色  16=暗角颗粒
所有替换都带断言，任何一处不匹配就整体不写。
"""
import io, sys

P = r"D:\GAMESTUDIO\TURBBIT\scripts\race.gd"
s = io.open(P, encoding="utf-8").read()
orig = s

def rep(old, new, tag):
    global s
    n = s.count(old)
    if n == 0:
        print("MISS:", tag); sys.exit(1)
    s = s.replace(old, new, 1)
    print("ok:", tag)

# ---------- 0. 开关与新函数，插在 _draw_world_v2 之前 ----------
anchor0 = "func _draw_world_v2(cam_x: float) -> void:\n"
block0 = '''## POLISH 2026-11-23：五条画面统一，每条可由环境变量 POLISH 的位掩码单独关闭。
## 1 角色环境光 / 2 太阳光晕+水面闪点 / 4 大气雾+云漂 / 8 影子环境色 / 16 暗角颗粒
var polish_mask := -1
var _shadow_rgb := Color(0.03, 0.09, 0.12)
var _overlay_done := false


func _polish_ready() -> void:
	if polish_mask >= 0:
		return
	var sv := OS.get_environment("POLISH")
	polish_mask = 31
	if sv.is_valid_int():
		polish_mask = int(sv)
	if (polish_mask & 16) != 0:
		_setup_polish_overlay()


func _pol(n: int) -> bool:
	return (polish_mask & n) != 0


## 三区权重；归一化后用于角色光、影子色。
func _zone_weights(cam_x: float) -> Array:
	var z := LevelDataScript.ZONES
	return [maxf(0.0, _zone_layer_fade(cam_x, z[0])),
		maxf(0.0, _zone_layer_fade(cam_x, z[1])),
		maxf(0.0, _zone_layer_fade(cam_x, z[2]))]


func _mix3(a: Color, b: Color, c: Color, w: Array) -> Color:
	var tot: float = float(w[0]) + float(w[1]) + float(w[2])
	if tot < 0.001:
		return a
	return (a * float(w[0]) + b * float(w[1]) + c * float(w[2])) * (1.0 / tot)


## POLISH-1：角色跟着区域光走。Z3 落日下再白就成贴纸。
func _apply_actor_tint(cam_x: float) -> void:
	if cutout_rig == null or not _pol(1):
		return
	var w := _zone_weights(cam_x)
	cutout_rig.modulate = _mix3(Color(1.12, 1.10, 1.06),
		Color(1.05, 1.09, 1.13), Color(1.15, 0.97, 0.89), w)


## POLISH-8：影子颜色跟区域走。落日下影子偏紫褐，不是冷青。
func _update_shadow_rgb(cam_x: float) -> void:
	if not _pol(8):
		_shadow_rgb = Color(0.03, 0.09, 0.12)
		return
	var w := _zone_weights(cam_x)
	_shadow_rgb = _mix3(Color(0.03, 0.09, 0.12),
		Color(0.03, 0.10, 0.13), Color(0.16, 0.08, 0.13), w)


## POLISH-2：落日水面的闪点，只在水是暖色时出现。
func _v2_sun_glints(cam_x: float, pal: Dictionary) -> void:
	if not _pol(2):
		return
	var sun_a := float(pal["sun"])
	if sun_a <= 0.01:
		return
	var sx := cam_x + 300.0
	for i in 12:
		var gy := 468.0 + float((i * 43) % 8) * 48.0
		var spread := 90.0 + (gy - 468.0) * 0.85
		var gx := sx + sin(float(i) * 1.73) * spread
		var tw := _wave_t * 1.7 + float(i) * 2.31
		var a := (0.18 + 0.16 * sin(tw)) * sun_a
		if a <= 0.02:
			continue
		draw_set_transform(Vector2(gx, gy), 0.0, Vector2(2.4, 1.0))
		draw_circle(Vector2.ZERO, 2.4, Color(1.0, 0.95, 0.74, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## POLISH-16：极轻暗角 + 极淡颗粒，压掉矢量平涂的塑料感。
func _setup_polish_overlay() -> void:
	if _overlay_done:
		return
	_overlay_done = true
	var layer := CanvasLayer.new()
	layer.name = "PolishOverlay"
	layer.layer = 12
	add_child(layer)
	var rect := ColorRect.new()
	rect.name = "Grade"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = get_viewport_rect().size
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float vig_strength = 0.20;
uniform float grain_strength = 0.022;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - vec2(0.5);
	float v = clamp(length(d * vec2(1.0, 0.80)) * 1.30, 0.0, 1.0);
	float vig = smoothstep(0.42, 1.04, v) * vig_strength;
	float g = hash(uv * vec2(1920.0, 1080.0) + vec2(floor(TIME * 12.0), floor(TIME * 9.0)));
	COLOR = vec4(0.02, 0.03, 0.05, vig + abs(g - 0.5) * grain_strength);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	layer.add_child(rect)


'''
rep(anchor0, block0 + anchor0, "block0")

# ---------- 1. _draw 开头初始化 ----------
rep("""func _draw() -> void:
	_wave_t = Time.get_ticks_msec() * 0.001
	_wave_mesh_keep.clear()
""", """func _draw() -> void:
	_wave_t = Time.get_ticks_msec() * 0.001
	_wave_mesh_keep.clear()
	_polish_ready()
""", "draw-head")

rep("""	var cam_x: float = camera.position.x if camera != null else turtle.position.x
""", """	var cam_x: float = camera.position.x if camera != null else turtle.position.x
	_update_shadow_rgb(cam_x)
""", "shadow-update")

# ---------- 2. 角色染色，画在角色之后（_draw 末尾） ----------
rep("""	# 制作人质检：去掉全屏泛白；撞击反馈只保留 hitstop/震动/角色局部表现。
""", """	if cutout_rig != null:
		_apply_actor_tint(cam_x)
	# 制作人质检：去掉全屏泛白；撞击反馈只保留 hitstop/震动/角色局部表现。
""", "actor-tint")

# ---------- 3. 太阳光晕 ----------
rep("""		for k in 3:
			var rad := 86.0 + k * 58.0
			draw_circle(Vector2(sx, 64.0), rad,
				Color(1.0, 0.92, 0.70, 0.16 * sun_a * (1.0 - k * 0.28)))
""", """		for k in 3:
			var rad := 86.0 + k * 58.0
			draw_circle(Vector2(sx, 64.0), rad,
				Color(1.0, 0.92, 0.70, 0.16 * sun_a * (1.0 - k * 0.28)))
		if _pol(2):
			# 大范围气氛晕：把太阳周围天空整体抬亮，不像贴了个圆。
			for k in 4:
				var r2 := 150.0 + k * 96.0
				draw_circle(Vector2(sx, 64.0), r2,
					Color(1.0, 0.86, 0.62, 0.09 * sun_a * (1.0 - k * 0.22)))
			# 地平线暖压：太阳这一侧的水天线更亮。
			var hz: Color = pal["hor"]
			_v2_grad(sx - 520.0, 256.0, sx + 520.0, 300.0,
				Color(hz.r, hz.g, hz.b, 0.0),
				Color(1.0, 0.78, 0.52, 0.11 * sun_a))
""", "sun-glow")

# ---------- 4. 云漂 ----------
rep("""	var ps := _layer_screen_positions(cam_x, 0.08, 620.0, 4, 120.0)
""", """	var drift := _wave_t * 52.0 if _pol(4) else 0.0
	var ps := _layer_screen_positions(cam_x + drift, 0.08, 620.0, 4, 120.0)
""", "cloud1")

rep("""	var ps2 := _layer_screen_positions(cam_x, 0.05, 820.0, 3, 380.0)
""", """	var ps2 := _layer_screen_positions(cam_x + drift * 0.7, 0.05, 820.0, 3, 380.0)
""", "cloud2")

# ---------- 5. 远山大气雾 ----------
rep("""	var col: Color = pal["sil"]
	col.a = 0.62
""", """	var col: Color = pal["sil"]
	col.a = 0.62
	if _pol(4):
		# 大气透视：远处礁影往地平线色退 45%，并压低不透明度。
		var hz0: Color = pal["hor"]
		col = Color(lerpf(col.r, hz0.r, 0.45), lerpf(col.g, hz0.g, 0.45),
			lerpf(col.b, hz0.b, 0.45), 0.50)
""", "farland-fog")

rep("""			Vector2(sx + 250.0, 300.0), Vector2(sx, 300.0),
		]), col)
""", """			Vector2(sx + 250.0, 300.0), Vector2(sx, 300.0),
		]), col)
	if _pol(4):
		# 水天线前一整条极淡的空气雾，把远景和近水分开。
		var hz1: Color = pal["hor"]
		_v2_grad(cam_x - 900.0, 244.0, cam_x + 900.0, 312.0,
			Color(hz1.r, hz1.g, hz1.b, 0.0),
			Color(hz1.r, hz1.g, hz1.b, 0.16))
""", "farland-haze")

# ---------- 6. 影子颜色接环境 ----------
rep("""				Color(0.02, 0.10, 0.16, 0.15 * k))
""", """				Color(_shadow_rgb.r, _shadow_rgb.g, _shadow_rgb.b, 0.17 * k))
""", "turtle-shadow")

rep("""		Color(0.03, 0.09, 0.12, alpha * 0.28))
	draw_circle(Vector2.ZERO, width * 0.44 * k,
		Color(0.03, 0.09, 0.12, alpha))
""", """		Color(_shadow_rgb.r, _shadow_rgb.g, _shadow_rgb.b, alpha * 0.28))
	draw_circle(Vector2.ZERO, width * 0.44 * k,
		Color(_shadow_rgb.r, _shadow_rgb.g, _shadow_rgb.b, alpha))
""", "soft-shadow")

# ---------- 7. 闪点调用 ----------
rep("""	_v2_waterline(cam_x)
	_v2_wipe_foam(cam_x, wipe, wipe_tint)
""", """	_v2_waterline(cam_x)
	_v2_wipe_foam(cam_x, wipe, wipe_tint)
	_v2_sun_glints(cam_x, pal)
""", "glints-call")

io.open(P, "w", encoding="utf-8").write(s)
print("PATCHED, delta lines:", s.count("\n") - orig.count("\n"))
