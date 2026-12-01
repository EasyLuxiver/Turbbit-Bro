extends Node
## 2026-12-01（制作人）：鲨鱼群跟随取证——
## 每一拍出手时，锁定点 tx 应该贴着玩家这一刻的 x（旧逻辑锁在入场锚点，会差几百 px）。
const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")
var race
var seen := 0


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
	var start_x := 0.0
	for g in race.hazard_groups:
		if String(g.get("group", "")) == "shark6":
			start_x = (g["rects"][0] as Rect2).position.x
			break
	print("PACK follow probe start_x=", int(start_x))
	race.turtle.reset(Vector2(start_x - 900.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.base_speed = 230.0
	race.turtle.speed = 230.0
	for i in 1300:
		await get_tree().physics_frame
		var log_arr: Array = race._shark_pack_log
		while seen < log_arr.size():
			var e: Dictionary = log_arr[seen]
			seen += 1
			print("PACKLOG ", e.get("event", ""), " who=", e.get("who", ""),
				" x=", e.get("x", "-"), " turtle=", int(race.turtle.position.x),
				" phase=", e.get("phase", ""))
		var ph := String(race._shark_pack.get("shark6", {}).get("phase", ""))
		if ph == "DONE" and seen >= log_arr.size():
			break
	print("PACK follow done phase=",
		race._shark_pack.get("shark6", {}).get("phase", ""),
		" turtle=", int(race.turtle.position.x))
	get_tree().quit(0)
