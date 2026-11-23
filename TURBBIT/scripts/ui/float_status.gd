extends Node2D
## 角色身上的两个计量：
##   · 兔子头顶：三颗氧气气泡（只有当前操控兔子时显示）
##   · 乌龟壳下：三只拳头（只有当前操控乌龟时显示；体力系统冻结，先只展示）
## 画在角色之后，不会被身体/耳朵挡住。没有闪烁或惩罚效果。

const Tuning = preload("res://scripts/systems/tuning.gd")

var race: Node
var _fist_tex: Texture2D


func _ready() -> void:
	_fist_tex = load("res://art_source/ui/generated/icon_fist.png") as Texture2D
	if _fist_tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(
			"res://art_source/ui/generated/icon_fist.png"))
		if img != null:
			_fist_tex = ImageTexture.create_from_image(img)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if race == null or race.turtle == null or race.rabbit == null:
		return
	if bool(race.get_meta("intro_dock", false)):
		return
	var control := String(GameManager.current_control)
	if control == "rabbit":
		_draw_oxygen()
	elif control == "turtle":
		_draw_charges()


func _draw_oxygen() -> void:
	var r: float = clampf(GameManager.oxygen / Tuning.OXYGEN_MAX, 0.0, 1.0)
	if r <= 0.01:
		return
	var hr: Rect2 = race.cutout_rig.part_rect_global("r_head")
	if hr.size.x <= 1.0:
		return
	# 正上方：角色正中间那条竖线（r_torso 骨骼的世界 X）。
	var cx := hr.get_center().x
	if race.cutout_rig != null and race.cutout_rig.bones.has("r_torso"):
		cx = race.cutout_rig.bones["r_torso"].global_position.x
	var center := Vector2(cx, hr.position.y - 12.0)
	var remaining: float = r * 3.0
	var t := Time.get_ticks_msec() * 0.006
	for i in 3:
		var state: Dictionary = race.oxygen_bubble_state(i, remaining)
		var fill: float = float(state["fill"])
		if fill <= 0.02:
			continue
		var col: Color = state["color"]
		col.a = 0.22 + 0.72 * fill
		var p := center + Vector2(float(i - 1) * 17.0, 0.0)
		var pulse := 0.88 + 0.12 * absf(sin(t * 2.2 + float(i)))
		draw_circle(p, 7.0, Color(col.r, col.g, col.b, col.a * pulse))
		draw_circle(p - Vector2(2.0, 2.0), 2.2,
			Color(1, 1, 1, 0.55 * col.a * pulse))
		draw_arc(p, 8.5, 0, TAU, 14,
			Color(col.r, col.g, col.b, 0.45 * col.a), 1.2)


func _draw_charges() -> void:
	var sr: Rect2 = race.cutout_rig.part_rect_global("t_shell")
	if sr.size.x <= 1.0:
		return
	var cx := sr.get_center().x
	if race.cutout_rig != null and race.cutout_rig.bones.has("t_shell"):
		cx = race.cutout_rig.bones["t_shell"].global_position.x
	var anchor := Vector2(cx, sr.end.y + 14.0)
	var gap := 24.0
	var start := anchor - Vector2(gap, 0.0)
	for i in 3:
		var c := start + Vector2(float(i) * gap, 0.0)
		draw_circle(c, 10.5, Color(0.07, 0.06, 0.05, 0.55))
		draw_arc(c, 10.0, 0.0, TAU, 20, Color(0.08, 0.06, 0.04, 0.7), 1.4)
		if _fist_tex != null:
			draw_texture_rect(_fist_tex,
				Rect2(c - Vector2(9, 9), Vector2(18, 18)), false)
		else:
			draw_circle(c, 8.0, Color(1.0, 0.74, 0.54))
