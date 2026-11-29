extends Node
## 河豚群连撞取证：乌龟从左边一直往前走，统计“撞了几下、分别在第几帧”。
## 用法：Godot_v4.7-stable_win64_console.exe --headless --path TURBBIT res://scenes/gang_hit_probe.tscn

const RACE := preload("res://scenes/race.tscn")

var race
var _frame := 0
var _hits: Array = []


func _ready() -> void:
	await get_tree().process_frame
	AudioManager.sound_played.connect(_on_sfx)
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race.turtle.reset(Vector2(16180.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	for i in 420:
		_frame = i
		await get_tree().physics_frame
	print("GANGHIT hits=", _hits.size(), " detail=", _hits,
		" destroyed=", race.destroyed_groups.keys(),
		" x=", race.turtle.position.x)
	get_tree().quit(0)


func _on_sfx(id: String) -> void:
	if id != "hit_hard":
		return
	var key := ""
	var r := Rect2()
	for g in race.hazard_groups:
		if String(g.get("kind", "")) == "PUFFER_GANG":
			key = String(g.get("group", ""))
			r = race.hazard_rect_live(g, 0)
			break
	_hits.append([_frame, snappedf(race.turtle.position.x, 1.0), key,
		str(r), str(race.turtle.get_body_rect())])
