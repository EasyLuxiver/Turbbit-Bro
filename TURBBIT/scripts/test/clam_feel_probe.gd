extends Node
## 2026-12-01（制作人）：河蚌两件事——
## 1) 兔子从上方落到蚌顶能像溜冰一样滑过去，滑到对侧才掉；
## 2) 乌龟巡航靠近河蚌时平滑压到蚌下沿以下，不再每帧推/浮对抗（抽搐）。
const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")
var race
var clam: Dictionary = {}


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race._cameo_done = true
	race._wizard_beat_done = true
	race._rice_hint_done = true
	race.load_level(LevelDataScript.groups(), [])
	for g in race.hazard_groups:
		if String(g.get("group", "")) == "gate1":
			clam = g
			break
	await _test_skate()
	await _test_guide()
	await _test_buoy_skate()
	print("CLAMFEEL done")
	get_tree().quit(0)


func _test_skate() -> void:
	var rect: Rect2 = race.hazard_rect_live(clam, 0)
	GameManager.accident_state = "NONE"
	race.hit_groups.clear()
	if race.get("hit_roles") != null:
		race.hit_roles.clear()
	race.rabbit.reset()
	race.rabbit.state = "FALLING"
	race.rabbit.velocity = Vector2(220.0, 0.0)
	race.rabbit.position = Vector2(rect.position.x + 30.0, rect.position.y - 120.0)
	race.turtle.reset(Vector2(rect.position.x - 600.0, race.surface_ref()))
	race.mount.reset()
	race.mount.mark_airborne()
	var dt := 1.0 / 60.0
	var on_top := 0
	var fell_at := -1.0
	var top_y := rect.position.y
	for i in 90:
		race.rabbit.velocity.y += 900.0 * dt
		race.rabbit.position += race.rabbit.velocity * dt
		race.rabbit.position.x += 220.0 * dt
		race._check_hazards()
		var rb: Rect2 = race.rabbit.get_body_rect()
		if absf(rb.end.y - top_y) < 3.0:
			on_top += 1
		if on_top > 0 and rb.position.x > rect.end.x - 6.0 and fell_at < 0.0:
			fell_at = race.rabbit.position.x
	print("CLAMFEEL skate rect=", rect, " on_top_frames=", on_top,
		" released_at_x=", snappedf(fell_at, 1.0),
		" (clam_right=", snappedf(rect.end.x, 1.0), ")")


func _test_buoy_skate() -> void:
	var g: Dictionary = race.hazard_groups[0]
	for gg in race.hazard_groups:
		if String(gg.get("group", "")) == "rock3":
			g = gg
			break
	var rect: Rect2 = race.hazard_rect_live(g, 0)
	GameManager.accident_state = "NONE"
	race.rabbit.reset()
	race.rabbit.state = "FALLING"
	race.rabbit.velocity = Vector2(220.0, 0.0)
	race.rabbit.position = Vector2(rect.position.x + 20.0, rect.position.y - 110.0)
	race.turtle.reset(Vector2(rect.position.x - 600.0, race.surface_ref()))
	race.mount.reset()
	race.mount.mark_airborne()
	var dt := 1.0 / 60.0
	var on_top := 0
	var fell_at := -1.0
	for i in 80:
		race.rabbit.velocity.y += 900.0 * dt
		race.rabbit.position += race.rabbit.velocity * dt
		race.rabbit.position.x += 220.0 * dt
		race._check_hazards()
		var rb: Rect2 = race.rabbit.get_body_rect()
		if absf(rb.end.y - rect.position.y) < 3.0:
			on_top += 1
		if on_top > 0 and rb.position.x > rect.end.x - 6.0 and fell_at < 0.0:
			fell_at = race.rabbit.position.x
	print("CLAMFEEL buoy_skate on_top=", on_top, " released_at_x=",
		snappedf(fell_at, 1.0), " (right=", snappedf(rect.end.x, 1.0), ")")


func _test_guide() -> void:
	var rect: Rect2 = race.hazard_rect_live(clam, 0)
	GameManager.accident_state = "NONE"
	race.hit_groups.clear()
	if race.get("hit_roles") != null:
		race.hit_roles.clear()
	race.turtle.reset(Vector2(rect.position.x - 300.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._bonk_anim_active = false
	race._bonk_key = ""
	# 场景：潜下去之后在蚌前松开 ↓（最容易“浮起来被蚌挤”的时刻）。
	GameManager.current_control = "turtle"
	Input.action_press("down")
	var released := false
	var prev_y: float = race.turtle.position.y
	var prev_dy := 0.0
	var flips := 0
	var max_abs := 0.0
	var y_at_clam := 0.0
	var inside := false
	for i in 160:
		await get_tree().physics_frame
		var x: float = race.turtle.position.x
		if not released and x > rect.position.x - 120.0:
			released = true
			Input.action_release("down")
		var y: float = race.turtle.position.y
		var dy := y - prev_y
		inside = x > rect.position.x - 20.0 and x < rect.end.x - 20.0
		if i % 30 == 0:
			print("CLAMFEEL g i=", i, " x=", int(x), " y=", int(y),
				" ad=", snappedf(race.turtle.autodrift_px, 0.1),
				" spd=", int(race.turtle.speed), " bonk=", race._bonk_anim_active)
		if inside:
			if dy * prev_dy < -1e-4:
				flips += 1
			max_abs = maxf(max_abs, absf(dy))
			y_at_clam = y
		prev_y = y
		prev_dy = dy
		if x > rect.end.x + 200.0:
			break
	Input.action_release("down")
	print("CLAMFEEL guide y_at_clam=", snappedf(y_at_clam, 1.0),
		" (clam_bottom=", snappedf(rect.end.y, 1.0), ") max_step=",
		snappedf(max_abs, 0.1), " sign_flips=", flips)
