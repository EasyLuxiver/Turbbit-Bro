extends Control
## 开场覆盖层：黑缝、连接左屏的码头、入水水花、ESC 跳过。
## 不画角色/场景——后面就是真实的 race.tscn。

var race: Node
var puffs: Array = []
var t := 0.0
var open_p := 0.0
var fade := 0.0

const SURFACE := 300.0

var _skip: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_skip = Label.new()
	_skip.text = Locale.t("intro.skip")
	_skip.add_theme_font_size_override("font_size", 18)
	_skip.add_theme_color_override("font_color", Color(0.85, 0.94, 1.0))
	_skip.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_skip.add_theme_constant_override("shadow_offset_x", 2)
	_skip.add_theme_constant_override("shadow_offset_y", 2)
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_skip)


func _process(delta: float) -> void:
	t += delta
	var vp := size if size.x > 1.0 else get_viewport().get_visible_rect().size
	_skip.size = Vector2(vp.x, 26)
	_skip.position = Vector2(0, vp.y - 38)
	_skip.modulate.a = 0.55 + 0.25 * absf(sin(t * 2.0))
	for i in range(puffs.size() - 1, -1, -1):
		puffs[i]["age"] = float(puffs[i]["age"]) + delta
		if float(puffs[i]["age"]) > 0.55:
			puffs.remove_at(i)
	queue_redraw()


func _draw() -> void:
	var vp := size if size.x > 1.0 else get_viewport().get_visible_rect().size
	var cam := Vector2.ZERO
	if race != null and race.camera != null:
		cam = race.camera.position
	# 黑缝
	var half: float = vp.y * 0.5 * (1.0 - open_p)
	if half > 0.5:
		draw_rect(Rect2(0, 0, vp.x, half), Color(0.01, 0.02, 0.03))
		draw_rect(Rect2(0, vp.y - half, vp.x, half), Color(0.01, 0.02, 0.03))
	# 码头：从屏幕左侧一直连到起点，不是浮在空中的一小块
	_draw_dock(vp, cam)
	# 水花
	if race != null and race.has_meta("intro_splash"):
		_draw_splash(vp, cam, race.get_meta("intro_splash"))
	# 卡通尘土/水花
	for puff in puffs:
		_draw_puff(vp, cam, puff)
	# 末尾淡出
	if fade > 0.0:
		draw_rect(Rect2(0, 0, vp.x, vp.y), Color(0, 0, 0, clampf(fade, 0.0, 1.0)))


func _draw_puff(vp: Vector2, cam: Vector2, puff: Dictionary) -> void:
	var age := float(puff.get("age", 0.0))
	var k := clampf(age / 0.45, 0.0, 1.0)
	if k >= 1.0:
		return
	var p := _world_to_screen(puff.get("pos", Vector2.ZERO), vp, cam)
	if String(puff.get("kind", "dust")) == "dust":
		for i in 3:
			var a := -PI * 0.2 + i * 0.5
			var d := 12.0 + k * 36.0
			draw_circle(p + Vector2(cos(a), sin(a)) * d, 5.0 * (1.0 - k),
				Color(0.85, 0.78, 0.62, 0.7 * (1.0 - k)))
	else:
		for i in 5:
			var a2 := -PI * 0.15 - i * 0.28
			draw_circle(p + Vector2(cos(a2), sin(a2)) * (14.0 + k * 46.0),
				3.5 * (1.0 - k), Color(0.85, 0.97, 1.0, 0.8 * (1.0 - k)))


func _world_to_screen(p: Vector2, vp: Vector2, cam: Vector2) -> Vector2:
	return p - cam + vp * 0.5


func _draw_dock(vp: Vector2, cam: Vector2) -> void:
	# 一整条实心甲板：不切木板缝、不按屏幕重新排桩，平移时不会“一节一节长”。
	var start := 400.0
	var left_world := start - 4000.0
	var right_world := start - 10.0
	var top := SURFACE - 70.0
	var p0 := _world_to_screen(Vector2(left_world, top), vp, cam)
	var p1 := _world_to_screen(Vector2(right_world, top), vp, cam)
	var w := p1.x - p0.x
	if w <= 0.0:
		return
	var wood := Color(0.42, 0.33, 0.22)
	var dark := Color(0.30, 0.23, 0.15)
	# 甲板（实心一条）
	draw_rect(Rect2(p0.x, p0.y, w, 18.0), wood)
	draw_rect(Rect2(p0.x, p0.y + 18.0, w, 8.0), dark)
	# 外侧护栏（同样一条）
	draw_rect(Rect2(p0.x, p0.y - 12.0, w, 6.0), wood)
	# 木桩：按世界坐标固定，不跟着屏幕重排
	var wx := -3600.0
	while wx < start - 20.0:
		var sp := _world_to_screen(Vector2(wx, top), vp, cam)
		if sp.x > -40.0 and sp.x < vp.x + 40.0:
			draw_rect(Rect2(sp.x, sp.y + 26.0, 12.0, 170.0), dark)
			draw_rect(Rect2(sp.x - 5.0, sp.y + 26.0, 22.0, 6.0), wood)
			draw_rect(Rect2(sp.x, sp.y - 12.0, 6.0, 12.0), dark)
		wx += 110.0


func _draw_splash(vp: Vector2, cam: Vector2, data: Dictionary) -> void:
	var age := float(data.get("age", 0.0))
	var p0: Vector2 = data.get("pos", Vector2.ZERO)
	var p := _world_to_screen(p0, vp, cam)
	var k := clampf(age / 0.45, 0.0, 1.0)
	if k >= 1.0:
		return
	for i in 7:
		var a := -PI * 0.1 - i * 0.2
		var d := 12.0 + k * 54.0
		draw_circle(p + Vector2(cos(a), sin(a)) * d, 3.6 * (1.0 - k),
			Color(0.85, 0.97, 1.0, 0.8 * (1.0 - k)))
	draw_arc(p, 20.0 + k * 40.0, PI, TAU, 18, Color(0.85, 0.97, 1.0, 0.6 * (1.0 - k)), 2.0)
