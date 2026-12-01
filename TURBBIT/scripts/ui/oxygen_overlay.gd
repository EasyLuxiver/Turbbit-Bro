extends Node2D
## 兔子头顶的三颗氧气气泡。单独一层（z=41），压在憋气整身图（z=35）
## 和潜水正片叠底（z=39）之上，否则一憋气就看不见。
var race: Node
var _was_on := false


func _ready() -> void:
	z_index = 41
	z_as_relative = false


func _process(_delta: float) -> void:
	if race == null or not is_instance_valid(race):
		return
	var on: bool = race.has_method("oxygen_bubbles_visible") 		and race.oxygen_bubbles_visible()
	if on or on != _was_on:
		_was_on = on
		queue_redraw()


func _draw() -> void:
	if race == null or not is_instance_valid(race):
		return
	if not race.has_method("oxygen_bubbles_visible") or not race.oxygen_bubbles_visible():
		return
	if race.rabbit == null:
		return
	# 2026-11-26（制作人定）：没回满就一直显示——水面上也显示，
	# 这样“用下潜躲掉一个该跳的障碍”掉的这颗气泡玩家看得见。
	# 满格与否由 race._should_show_oxygen_bubbles() 判断。
	var r: float = clampf(GameManager.oxygen / Tuning.OXYGEN_MAX, 0.0, 1.0)
	if r <= 0.01:
		return
	var remaining := r * 3.0
	# 2026-11-26（制作人）：气泡必须在兔子头顶上方，不能压到身体/耳朵。
	# 有拆件时直接用头部件的上沿；取不到时退回一个明确高过头顶的偏移。
	var center: Vector2 = race.rabbit.position + Vector2(0.0, -96.0)
	if race.cutout_rig != null and race.cutout_rig.has_method("part_rect_global"):
		var hr: Rect2 = race.cutout_rig.part_rect_global("r_head")
		# 2026-11-28（制作人）：气泡偶尔在水下不显示——拆件在潜水/换姿态的
		# 某些帧里 r_head 会返回原点附近的框（骨没更新），气泡就被画到画面
		# 左上角去了。只接受“确实在兔子身边”的头框，否则用固定偏移。
		var sane: bool = hr.size.x > 1.0 			and hr.get_center().distance_to(race.rabbit.position) < 260.0
		if sane:
			var torso_x: float = hr.get_center().x
			if race.cutout_rig.bones.has("r_torso"):
				torso_x = race.cutout_rig.bones["r_torso"].global_position.x
			center = Vector2(torso_x, hr.position.y - 20.0)
	var t := Time.get_ticks_msec() * 0.006
	for i in 3:
		var state: Dictionary = race.oxygen_bubble_state(i, remaining)
		var fill: float = float(state["fill"])
		if fill <= 0.02:
			continue
		var col: Color = state["color"]
		col.a = 0.22 + 0.72 * fill
		var p := center + Vector2(float(i - 1) * 26.0, -absf(float(i - 1)) * 4.0)
		var pulse := 0.88 + 0.12 * absf(sin(t * 2.2 + float(i)))
		draw_circle(p, 9.5, Color(col.r, col.g, col.b, col.a * pulse))
		draw_circle(p - Vector2(3.0, 3.0), 3.0,
			Color(1, 1, 1, 0.55 * col.a * pulse))
