extends Node
## 2026-12-01（制作人）：兔子实体推出每帧封顶 10 px，深埋浮标也不能一帧瞬移。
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
	race.load_level(LevelDataScript.groups(), [])
	var g: Dictionary = {}
	for gg in race.hazard_groups:
		if String(gg.get("group", "")) == "rock3":
			g = gg
			break
	var rect: Rect2 = race.hazard_rect_live(g, 0)
	race.rabbit.reset()
	race.rabbit.state = "FALLING"
	race.rabbit.velocity = Vector2.ZERO
	race.rabbit.position = rect.get_center()
	var prev: Vector2 = race.rabbit.position
	var max_step := 0.0
	for i in 30:
		race._resolve_rabbit_solid()
		max_step = maxf(max_step, race.rabbit.position.distance_to(prev))
		prev = race.rabbit.position
	print("RABSOLID rect=", rect, " max_step=", snappedf(max_step, 0.1),
		" final=", race.rabbit.position,
		" clear=", not race.rabbit.get_body_rect().intersects(rect))
	get_tree().quit(0)
