extends Node
## PHASE4：第二次障碍扩展验证。两种不同的响应类别，只靠数据接入。

const CollisionResolver = preload("res://scripts/systems/collision_resolver.gd")
const LevelData = preload("res://scripts/systems/level_data.gd")

var is_runner := false
var race: Node
var failures: Array[String] = []


func _ready() -> void:
	if not is_runner:
		var runner := Node.new()
		runner.set_script(get_script())
		runner.set("is_runner", true)
		get_tree().root.add_child.call_deferred(runner)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await _run()


func _run() -> void:
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 5:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_no_finish = true
	race.load_level([], [])
	_test_bar_response()
	_test_overhead_response()
	_test_no_kind_branch()
	_test_no_leftovers()
	print("STAGE74 OBSTACLE EXTENSION: "
		+ ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _setup(pos: Vector2) -> void:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	GameManager.current_control = "turtle"
	race.test_disable_hazards = false
	race.turtle.reset(pos)
	race.turtle.speed = 0.0
	race.turtle.base_speed = 220.0
	race.turtle.leap_active = false
	race.turtle.stamina = 180.0
	race._bonk_anim_active = false
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()


func _group(key: String, kind: String, rects: Array) -> Dictionary:
	return {"group": key, "zone": 1, "kind": kind, "identity": "test",
		"rects": rects, "motion": {}, "hint": "", "action": "", "lesson": "",
		"combo": "", "dual": false, "relay": false}


## block_bar：上/下沿是 SLIDE（法线朝上/下），左沿是 BLOCK（法线朝左）。
func _test_bar_response() -> void:
	race.TURTLE_RESPONSE["TEST_BAR"] = {"response": "block_bar",
		"head": true, "body": true}
	var rect := Rect2(1200.0, 300.0, 200.0, 40.0)
	race.hazard_groups = [_group("test_bar", "TEST_BAR", [rect])]
	# 壳从下方压进去：应走 SLIDE、法线朝下，并保持速度不归零。
	_setup(Vector2(1300.0, 350.0))
	var c1: Array = race.turtle_contacts()
	var slide := _first_solid(c1)
	_check("bar_belly_slide", not slide.is_empty()
		and int(slide["type"]) == CollisionResolver.SLIDE
		and Vector2(slide["normal"]) == Vector2.DOWN,
		"type=%s normal=%s" % [str(slide.get("type", -1)),
			str(slide.get("normal", Vector2.ZERO))])
	race.turtle.speed = 220.0
	race._resolve_turtle_solid()
	_check("bar_slide_no_direct_speed_write", is_equal_approx(race.turtle.speed, 220.0)
		and not race.turtle.get_body_rect().intersects(rect),
		"speed=%.1f body=%s" % [race.turtle.speed,
			str(race.turtle.get_body_rect())])
	# 从左侧压进去：应走 BLOCK、法线朝左。
	race.hazard_groups = [_group("test_bar", "TEST_BAR", [rect])]
	_setup(Vector2(1185.0, 320.0))
	var c2: Array = race.turtle_contacts()
	var block := _first_solid(c2)
	_check("bar_left_block", not block.is_empty()
		and int(block["type"]) == CollisionResolver.BLOCK
		and Vector2(block["normal"]) == Vector2.LEFT,
		"type=%s normal=%s" % [str(block.get("type", -1)),
			str(block.get("normal", Vector2.ZERO))])


## head_only + head_needs_leap：壳完全不碰，只有跃起时头才判 HIT。
func _test_overhead_response() -> void:
	race.TURTLE_RESPONSE["TEST_OVERHEAD"] = {"response": "head_only",
		"head": true, "body": false, "head_needs_leap": true}
	var rect := Rect2(1200.0, 250.0, 200.0, 80.0)
	race.hazard_groups = [_group("test_overhead", "TEST_OVERHEAD", [rect])]
	_setup(Vector2(1300.0, 300.0))
	race.turtle.leap_active = false
	var idle: Array = race.turtle_contacts()
	_check("overhead_no_body_block", _count(idle, CollisionResolver.BLOCK) == 0
		and _count(idle, CollisionResolver.SLIDE) == 0,
		"contacts=%d" % idle.size())
	race.turtle.leap_active = true
	var leap: Array = race.turtle_contacts()
	_check("overhead_leap_hit", _count(leap, CollisionResolver.HIT) == 1,
		"hit=%d" % _count(leap, CollisionResolver.HIT))


## 碰撞核心不得出现测试障碍的名字或 kind 分支。
func _test_no_kind_branch() -> void:
	var f := FileAccess.open("res://scripts/systems/collision_resolver.gd",
		FileAccess.READ)
	var src := f.get_as_text() if f != null else ""
	_check("core_has_no_test_kind", not src.contains("TEST_"),
		"contains_TEST=%s" % str(src.contains("TEST_")))
	_check("core_signature_data_driven",
		src.contains("\"response\"") and not src.contains("SURFACE_ROCK"),
		"response=%s rock=%s" % [str(src.contains("\"response\"")),
			str(src.contains("SURFACE_ROCK"))])


## 测试障碍只活在运行时配置里：关卡数据和正式脚本都不留引用。
func _test_no_leftovers() -> void:
	var spec_has := false
	for k in LevelData.KIND_SPEC.keys():
		if String(k).begins_with("TEST_"):
			spec_has = true
	_check("no_level_leftovers", not spec_has, "kind_spec_has_test=%s" % str(spec_has))
	race.TURTLE_RESPONSE.erase("TEST_BAR")
	race.TURTLE_RESPONSE.erase("TEST_OVERHEAD")
	_check("runtime_config_cleaned",
		not race.TURTLE_RESPONSE.has("TEST_BAR")
			and not race.TURTLE_RESPONSE.has("TEST_OVERHEAD"),
		"keys=%d" % race.TURTLE_RESPONSE.size())


func _first_solid(contacts: Array) -> Dictionary:
	for c in contacts:
		var t := int(c["type"])
		if t == CollisionResolver.BLOCK or t == CollisionResolver.SLIDE:
			return c
	return {}


func _count(contacts: Array, type: int) -> int:
	var n := 0
	for c in contacts:
		if int(c["type"]) == type:
			n += 1
	return n


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("  ok   " + name + "  " + detail)
	else:
		failures.append(name)
		print("  FAIL " + name + "  " + detail)
