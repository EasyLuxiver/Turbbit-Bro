extends Node
## 2026-12-01（制作人）：乌龟跳到河蚌上，应该往上滑出（能跳过去），不该横向卡回。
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
	race.load_level(LevelDataScript.groups(), [])
	var g: Dictionary = {}
	for gg in race.hazard_groups:
		if String(gg.get("group", "")) == "gate1":
			g = gg
			break
	var rect: Rect2 = race.hazard_rect_live(g, 0)
	var cx: float = rect.get_center().x
	var y0: float = rect.position.y + 12.0
	race.turtle.reset(Vector2(cx, y0))
	race.turtle.leap_active = true
	race.turtle.speed = 220.0
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.rabbit.state = "RIDING"
	var x_before: float = race.turtle.position.x
	var max_dx := 0.0
	var prev: Vector2 = race.turtle.position
	for i in 30:
		race._resolve_turtle_solid()
		var dx: float = absf(race.turtle.position.x - prev.x)
		max_dx = maxf(max_dx, dx)
		prev = race.turtle.position
	print("CLAMJUMP rect=", rect, " start_y=", int(y0),
		" end=", race.turtle.position, " dx_total=", snappedf(race.turtle.position.x - x_before, 0.1),
		" max_dx=", snappedf(max_dx, 0.1),
		" above_top=", race.turtle.get_body_rect().end.y <= rect.position.y)
	get_tree().quit(0)
