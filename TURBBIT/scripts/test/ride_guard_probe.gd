extends Node
## 2026-12-01（制作人）：骑乘兔被实心障碍压进壳里的回归——
## 正常骑乘经过河豚/河蚌/浮木时，兔子和挂载点的偏差必须是 0。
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
	for key in ["rock2", "gate1", "log6"]:
		await _case(key)
	print("RIDEGUARD done")
	get_tree().quit(0)


func _case(key: String) -> void:
	var g: Dictionary = groups_by_key.get(key, {})
	if g.is_empty():
		print("RIDEGUARD ", key, " MISSING")
		return
	var gx: float = (g["rects"][0] as Rect2).position.x
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race.hit_groups.clear()
	if race.get("hit_roles") != null:
		race.hit_roles.clear()
	race._bonk_anim_active = false
	race._bonk_anim_t = 0.0
	race._bonk_key = ""
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	race.turtle.reset(Vector2(gx - 500.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.base_speed = 230.0
	race.turtle.speed = 230.0
	var max_off := 0.0
	var frames_off := 0
	for i in 240:
		await get_tree().physics_frame
		if race.rabbit.state in ["RIDING", "CROUCHING"]:
			var off: float = race.rabbit.position.distance_to(
				race.turtle.get_mount_point())
			max_off = maxf(max_off, off)
			if off > 2.0:
				frames_off += 1
				print("RIDEOFF ", key, " i=", i, " off=", snappedf(off, 0.1),
					" state=", race.rabbit.state, " pos=", race.rabbit.position,
					" mount=", race.turtle.get_mount_point(),
					" vel=", race.rabbit.velocity,
					" perch=", race._rock_perch_active,
					" air=", race.rabbit.is_airborne())
	print("RIDEGUARD ", key, " max_off=", snappedf(max_off, 0.1),
		" frames_off=", frames_off, " x=", int(race.turtle.position.x))
