extends Node
## 2026-12-01：定位（不修）
## A) 海鸟：站着不动在鸟的判定带里，数 3 秒内被撞几次、鸟的相位怎么走。
## B) 章鱼触手：wall1/2/3 各用真实循环跃一次，看有没有被弹回。
const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")
var race
var groups := {}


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
		groups[String(g.get("group", ""))] = g
	print("SHARKFRAMES approach=", race._shark_approach.size(),
		" spin=", race._shark_spin.size(), " dash=", race._shark_dash.size())
	await _diag_gull()
	for w in ["wall1", "wall2", "wall3"]:
		await _diag_wall(w, 40.0)
		await _diag_wall(w, 150.0)
	await _diag_wall("wall1", -999.0)  # 不跳：真实循环撞上去
	await _diag_wall("wall1", 10.0)    # 贴脸才跳（晚跳）
	get_tree().quit(0)


func _diag_gull() -> void:
	var g: Dictionary = groups["bird1"]
	var band: Rect2 = g["rects"][0]
	GameManager.accident_state = "NONE"
	race.hit_groups.clear()
	if race.get("hit_roles") != null:
		race.hit_roles.clear()
	race.turtle.reset(Vector2(band.position.x - 120.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.base_speed = 0.0
	race.turtle.speed = 0.0
	var hits := 0
	var last_acc := ""
	for i in 180:
		await get_tree().physics_frame
		if GameManager.accident_state != last_acc:
			if GameManager.accident_state != "NONE":
				hits += 1
				print("GULLDIAG hit", hits, " at i=", i,
					" acc=", GameManager.accident_state,
					" roles=", race.hit_roles.get("bird1", {}))
			last_acc = GameManager.accident_state
		if i % 30 == 0:
			var pose: Dictionary = race.bird_pose(g)
			print("GULLDIAG i=", i, " phase=", pose.get("phase", ""),
				" d=", int(pose.get("d", 0)), " y=", int(pose.get("y", 0)),
				" hits=", hits)
	print("GULLDIAG total_hits=", hits,
		" dive_timer=", race._bird_dive_t.has("bird1"))


func _diag_wall(key: String, leap_at: float) -> void:
	var g: Dictionary = groups[key]
	var rect: Rect2 = race.hazard_rect_live(g, 1)
	GameManager.accident_state = "NONE"
	race.hit_groups.clear()
	if race.get("hit_roles") != null:
		race.hit_roles.clear()
	race._bonk_anim_active = false
	race._bonk_key = ""
	race.rabbit_stun = 0.0
	GameManager.accident_state = "NONE"
	if race.get("_wall_cleared") != null:
		race._wall_cleared.clear()
	var start_x: float = rect.position.x - 330.0
	race.turtle.reset(Vector2(start_x, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.base_speed = 230.0
	race.turtle.speed = 230.0
	var jumped := false
	var knocked := false
	for i in 300:
		await get_tree().physics_frame
		if leap_at > 0.0 and not jumped and race.turtle.position.x > start_x + leap_at:
			jumped = true
			race.turtle.start_leap()
		if race.hit_groups.has(key) or GameManager.accident_state != "NONE" \
				or race._bonk_anim_active:
			knocked = true
			print("WALLCASE ", key, " leap_at=", leap_at, " x=", int(race.turtle.position.x),
				" hits=", race.hit_groups.keys(),
				" acc=", GameManager.accident_state,
				" bonk=", race._bonk_anim_active, " bonkkey=", race._bonk_key,
				" cleared=", race._wall_cleared.has(key),
				" leap=", race.turtle.leap_active,
				" body=", race.turtle.get_body_rect())
			break
		if race.turtle.position.x > rect.end.x + 300.0:
			break
	print("WALLDIAG ", key, " leap_at=", leap_at, " knocked=", knocked, " x=", int(race.turtle.position.x),
		" cleared=", race._wall_cleared.has(key), " bonk_key=", race._bonk_key)
