extends Node2D
## 乌龟体力条：画在角色之后（场景树排在 cutout_rig 后面），跟着壳底走。
## 只读状态，不参与任何判定。

var race: Node


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if race == null or race.turtle == null:
		return
	if bool(race.get_meta("intro_dock", false)):
		return
	var st: float = clampf(float(race.turtle.stamina) / 100.0, 0.0, 1.0)
	var anchor: Vector2 = race.turtle.position + Vector2(0.0, 34.0)
	if race.cutout_rig != null and race.cutout_rig.has_method("part_rect_global"):
		var sr: Rect2 = race.cutout_rig.part_rect_global("t_shell")
		if sr.size.x > 1.0:
			anchor = Vector2(sr.get_center().x, sr.end.y + 12.0)
	var w := 58.0
	var h := 8.0
	var r := Rect2(anchor - Vector2(w * 0.5, h * 0.5), Vector2(w, h))
	draw_rect(r.grow(1.5), Color(0.10, 0.07, 0.05, 0.82))
	draw_rect(r, Color(0.20, 0.26, 0.24, 0.9))
	var col := Color(0.55, 0.90, 0.55)
	if st <= 0.2:
		col = Color(1.0, 0.36, 0.28)
	elif st <= 0.4:
		col = Color(1.0, 0.78, 0.32)
	elif st <= 0.8:
		col = Color(0.72, 0.92, 0.48)
	draw_rect(Rect2(r.position, Vector2(w * st, h)), col)
	if race.turtle.stamina_debt > 0.01:
		var dk: float = clampf(race.turtle.stamina_debt / 25.0, 0.0, 1.0)
		draw_rect(Rect2(r.position + Vector2(w * (1.0 - dk), 0.0),
			Vector2(w * dk, h)), Color(0.55, 0.10, 0.10, 0.85))
	for i in 2:
		var x := r.position.x + w * (float(i + 1) / 3.0)
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y),
			Color(0.10, 0.07, 0.05, 0.45), 1.0)
