extends Node
## 河蚌取证：把乌龟放到蚌前 260 px，按住 ↓，看能否穿过；记录是否卡住/被弹回。
const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")
var race
func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	var g := {}
	for gg in race.hazard_groups:
		if String(gg.get("kind", "")) == "DIVE_GATE":
			g = gg; break
	var gs: float = LevelDataScript.group_start(g)
	var ge: float = gs + float(g.get("w", 180.0))
	race.turtle.reset(Vector2(gs - 260.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	GameManager.set_control("turtle")
	var min_x := 1e9
	var max_x := -1e9
	for i in 300:
		if get_tree().paused:
			get_tree().paused = false
		# 先撞一下（不潜），第 120 帧之后再按 ↓，看能不能脱困。
		if i == 120:
			Input.action_press("down")
		if not is_instance_valid(race):
			print("CLAM race freed at i=", i); break
		GameManager.state = GameManager.GameState.RUNNING
		await get_tree().physics_frame
		min_x = minf(min_x, race.turtle.position.x)
		max_x = maxf(max_x, race.turtle.position.x)
		var key := String(g.get("group", ""))
		if race.hit_roles.has(key):
			var rr: Dictionary = race.hit_roles[key]
			print("CLAM HIT i=%d roles=%s rabbit=%s turtle=%s gate_left=%.0f" % [
				i, str(rr), str(race.rabbit.get_body_rect()),
				str(race.turtle.get_body_rect()), gs])
			race.hit_roles.erase(key)
		if i % 50 == 0:
			print("CLAM i=%d x=%.0f y=%.0f spd=%.0f state=%s gate=[%.0f..%.0f]" % [
				i, race.turtle.position.x, race.turtle.position.y, race.turtle.speed,
				race.turtle.state, gs, ge])
	Input.action_release("down")
	print("CLAM RESULT end_x=%.0f gate=[%.0f..%.0f] min=%.0f max=%.0f passed=%s" % [
		race.turtle.position.x, gs, ge, min_x, max_x,
		str(race.turtle.position.x > ge)])
	get_tree().quit(0)
