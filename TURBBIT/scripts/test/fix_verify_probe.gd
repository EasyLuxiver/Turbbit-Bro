extends Node
## 2026-12-01：海鸥必中 / 高墙跃过不补刀 / 浮标判定固定 —— 运行时核对。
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
	await _gull_case()
	await _wall_case()
	await _buoy_pickup_case()
	await _buoy_leap_case()
	await _buoy_case()
	await _slip_case()
	print("FIXVERIFY done")
	get_tree().quit(0)


func _fresh():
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
	race._wall_cleared.clear()


func _gull_case() -> void:
	_fresh()
	var g: Dictionary = groups["bird1"]
	var rect: Rect2 = race.hazard_rect_live(g, 0)
	race.turtle.reset(Vector2(rect.position.x - 650.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.base_speed = 230.0
	race.turtle.speed = 230.0
	var hit := false
	for i in 420:
		await get_tree().physics_frame
		if race.hit_groups.has("bird1") or GameManager.accident_state != "NONE":
			hit = true
			break
		if race.turtle.position.x > rect.end.x + 200.0:
			break
	print("FIXVERIFY gull1 standing_hit=", hit,
		" x=", int(race.turtle.position.x))


func _wall_case() -> void:
	_fresh()
	var g: Dictionary = groups["wall1"]
	var rect: Rect2 = race.hazard_rect_live(g, 1)
	var start_x: float = rect.position.x - 330.0
	race.turtle.reset(Vector2(start_x, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.base_speed = 230.0
	race.turtle.speed = 230.0
	# 在距离墙 230 px 时起跳
	var jumped := false
	var hit := false
	for i in 420:
		await get_tree().physics_frame
		if not jumped and race.turtle.position.x > start_x + 40.0:
			jumped = true
			race.turtle.start_leap()
		if race.hit_groups.has("wall1") or GameManager.accident_state != "NONE":
			hit = true
			break
		if race.turtle.position.x > rect.end.x + 300.0:
			break
	print("FIXVERIFY wall1 hit=", hit, " cleared=",
		race._wall_cleared.has("wall1"), " x=", int(race.turtle.position.x))


func _slip_case() -> void:
	_fresh()
	race.rabbit.state = "RIDING"
	race.turtle.reset(Vector2(3000.0, race.surface_ref()))
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._trigger_accident("RABBIT_SLIP")
	print("FIXVERIFY slip mount=", race.mount.state,
		" auto_rescuing=", race.mount.state == "RESCUING")


func _buoy_pickup_case() -> void:
	var g: Dictionary = groups["rock3"]
	var rect: Rect2 = race.hazard_rect_live(g, 0)
	_fresh()
	race.turtle.reset(Vector2(rect.get_center().x, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.state = "FALLING"
	race.rabbit.velocity = Vector2(220.0, 0.0)
	race.rabbit.position = Vector2(rect.position.x + 20.0, rect.position.y - 100.0)
	race.mount.reset()
	race.mount.mark_airborne()
	var snapped := false
	var min_dist := 1e9
	for i in 60:
		await get_tree().physics_frame
		if i % 4 == 0:
			print("BUOYDBG i=", i, " ry=", int(race.rabbit.position.y),
				" state=", race.rabbit.state, " mount=", race.mount.state,
				" over=", race._rabbit_over_platform(),
				" skate=", race._buoy_skate_active,
				" perch=", race._rock_perch_active,
				" ydiff=", int(race.rabbit.position.y - race.turtle.get_mount_point().y))
		var d: float = race.rabbit.position.distance_to(
			race.turtle.get_mount_point())
		min_dist = minf(min_dist, d)
		if race.mount.state == "RIDING" and d < 12.0:
			snapped = true
			break
	print("FIXVERIFY buoy_pickup snapped_to_shell=", snapped,
		" rabbit=", race.rabbit.state, " y=", int(race.rabbit.position.y),
		" min_dist_to_mount=", int(min_dist))


func _buoy_leap_case() -> void:
	var g: Dictionary = groups["rock3"]
	var rect: Rect2 = race.hazard_rect_live(g, 0)
	_fresh()
	var start_x: float = rect.position.x - 180.0
	race.turtle.reset(Vector2(start_x, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.base_speed = 220.0
	race.turtle.speed = 220.0
	var jumped := false
	var knocked := false
	for i in 200:
		await get_tree().physics_frame
		if not jumped and race.turtle.position.x > start_x + 40.0:
			jumped = true
			race.turtle.start_leap()
		if race.hit_groups.has("rock3") or GameManager.accident_state != "NONE" 				or race._bonk_anim_active:
			knocked = true
			print("LEAPDBG x=", int(race.turtle.position.x),
				" hits=", race.hit_groups.keys(),
				" acc=", GameManager.accident_state,
				" bonk=", race._bonk_anim_active, " bonkkey=", race._bonk_key,
				" leap=", race.turtle.leap_active)
			break
		if race.turtle.position.x > rect.end.x + 120.0:
			break
	print("FIXVERIFY buoy_leap knocked=", knocked,
		" x=", int(race.turtle.position.x))


func _buoy_case() -> void:
	var g: Dictionary = groups["rock3"]
	var r1: Rect2 = race.hazard_rect_live(g, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var r2: Rect2 = race.hazard_rect_live(g, 0)
	print("FIXVERIFY buoy static=", r1.is_equal_approx(r2), " r=", r1)
