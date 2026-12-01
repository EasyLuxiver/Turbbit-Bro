extends Node
## 2026-12-01（制作人）：从底下上浮撞到浮标 / 河蚌 / 章鱼触手时，
## 会不会横向瞬移。逐例：潜过去 → 在障碍下方松手下沉、按上 → 量最大单帧横移。
const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")
var race
var groups_by_key := {}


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
		groups_by_key[String(g.get("group", ""))] = g
	for spec in [["rock3", "buoy"], ["gate1", "clam"], ["wall1", "tentacle"]]:
		await _case(String(spec[0]), String(spec[1]))
	print("RISE done")
	get_tree().quit(0)


func _reset_at(x: float) -> void:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race.hit_groups.clear()
	if race.get("hit_roles") != null:
		race.hit_roles.clear()
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	race._bonk_anim_active = false
	race._bonk_anim_t = 0.0
	race._bonk_key = ""
	race._hitstop_t = 0.0
	race.turtle_hit_fx_t = 0.0
	race.turtle.reset(Vector2(x, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.base_speed = 230.0
	race.turtle.speed = 230.0
	# 下潜是乌龟的输入；探针直接把控制权给乌龟。
	GameManager.current_control = "turtle"


func _case(key: String, label: String) -> void:
	var g: Dictionary = groups_by_key.get(key, {})
	if g.is_empty():
		print("RISE ", label, " MISSING")
		return
	var rect0: Rect2 = g["rects"][0]
	# 直接放到障碍正下方，再按上——比从远处潜水稳。
	_reset_at(rect0.get_center().x - 30.0)
	race.turtle.position.y = rect0.end.y + 70.0
	race.turtle.speed = 0.0
	race.turtle.base_speed = 0.0
	await get_tree().physics_frame
	GameManager.current_control = "turtle"
	Input.action_press("up")
	var max_dx := 0.0
	var max_dy := 0.0
	var prev: Vector2 = race.turtle.position
	var contact := ""
	for i in 80:
		await get_tree().physics_frame
		var dx: float = absf(race.turtle.position.x - prev.x)
		var dy: float = absf(race.turtle.position.y - prev.y)
		max_dx = maxf(max_dx, dx)
		max_dy = maxf(max_dy, dy)
		prev = race.turtle.position
		var rect: Rect2 = race.hazard_rect_live(g, 0)
		var body: Rect2 = race.turtle.get_body_rect()
		if body.intersects(rect):
			contact = "contact y=%.0f" % race.turtle.position.y
		if (key == "rock3" and i > 70) or i < 3:
			print("RISESTEP ", key, " i=", i, " pos=", race.turtle.position,
				" dx=", snappedf(dx, 0.1), " dy=", snappedf(dy, 0.1),
				" leap=", race.turtle.leap_active, " bonk=", race._bonk_anim_active)
	Input.action_release("up")
	print("RISE ", key, "(", label, ") max_dx=", snappedf(max_dx, 0.1),
		" max_dy=", snappedf(max_dy, 0.1), " ", contact)
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
