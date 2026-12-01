extends Node
## 2026-12-01：wall2 晚跳时兔子为什么落水——逐帧。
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
	race._cameo_done = true
	race._wizard_beat_done = true
	race._rice_hint_done = true
	race.load_level(LevelDataScript.groups(), [])
	var g: Dictionary = {}
	for gg in race.hazard_groups:
		if String(gg.get("group", "")) == "wall2":
			g = gg
			break
	var rect: Rect2 = race.hazard_rect_live(g, 1)
	var start_x: float = rect.position.x - 330.0
	race.turtle.reset(Vector2(start_x, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.base_speed = 230.0
	race.turtle.speed = 230.0
	var jumped := false
	for i in 260:
		await get_tree().physics_frame
		if not jumped and race.turtle.position.x > start_x + 150.0:
			jumped = true
			race.turtle.start_leap()
			print("D2 leap x=", int(race.turtle.position.x))
		if jumped and i % 10 == 0:
			print("D2 i=", i, " x=", int(race.turtle.position.x),
				" ty=", int(race.turtle.position.y),
				" rabbit=", race.rabbit.state,
				" rpos=", race.rabbit.position,
				" mount=", race.mount.state,
				" leap=", race.turtle.leap_active,
				" acc=", GameManager.accident_state)
		if GameManager.accident_state != "NONE":
			print("D2 END i=", i, " acc=", GameManager.accident_state,
				" x=", int(race.turtle.position.x),
				" rabbit=", race.rabbit.state,
				" rpos=", race.rabbit.position,
				" mount=", race.mount.state)
			break
	get_tree().quit(0)
