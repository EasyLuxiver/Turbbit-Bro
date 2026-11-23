extends Node2D
## 乌龟三次短潜：壳下方三只小拳头。花掉一格会闪一下；
## 只在操控兔子时回格（把下潜绑回换人循环）。

var race: Node
var _fist_tex: Texture2D
var _last_charges := -1
var _flash_t := 0.0


func _ready() -> void:
	_fist_tex = load("res://art_source/ui/generated/icon_fist.png") as Texture2D
	if _fist_tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(
			"res://art_source/ui/generated/icon_fist.png"))
		if img != null:
			_fist_tex = ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	if race != null and race.turtle != null:
		var c: int = int(race.turtle.dive_charges)
		if _last_charges >= 0 and c < _last_charges:
			_flash_t = 0.28
		_last_charges = c
	_flash_t = maxf(_flash_t - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if race == null or race.turtle == null:
		return
	if bool(race.get_meta("intro_dock", false)):
		return
	var anchor: Vector2 = race.turtle.position + Vector2(0.0, 34.0)
	if race.cutout_rig != null and race.cutout_rig.has_method("part_rect_global"):
		var sr: Rect2 = race.cutout_rig.part_rect_global("t_shell")
		if sr.size.x > 1.0:
			anchor = Vector2(sr.get_center().x, sr.end.y + 14.0)
	var charges: int = int(race.turtle.dive_charges)
	var gap := 24.0
	var start := anchor - Vector2(gap, 0.0)
	for i in 3:
		var c := start + Vector2(float(i) * gap, 0.0)
		var on := i < charges
		# 空槽也留一个暗圆底，位置固定，方便读“还剩几格”。
		draw_circle(c, 10.5, Color(0.07, 0.06, 0.05, 0.55))
		draw_arc(c, 10.0, 0.0, TAU, 20, Color(0.08, 0.06, 0.04, 0.7), 1.4)
		if on:
			if _fist_tex != null:
				draw_texture_rect(_fist_tex,
					Rect2(c - Vector2(9, 9), Vector2(18, 18)), false)
			else:
				draw_circle(c, 8.0, Color(1.0, 0.74, 0.54))
		if _flash_t > 0.0 and i == charges:
			draw_arc(c, 10.5, 0.0, TAU, 22,
				Color(1.0, 0.96, 0.78, _flash_t / 0.28), 2.2)
	# 只剩最后一格：外圈红色提示。
	if charges == 1:
		for i in 3:
			if i < charges:
				draw_arc(start + Vector2(float(i) * gap, 0.0), 10.6, 0.0, TAU, 22,
					Color(1.0, 0.35, 0.28, 0.75), 2.0)
