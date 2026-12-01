extends Node
## PHASE2：裁决层专项。多接触 / 壳先头后 / Q 弹期间 / 离开恢复 / 数据驱动新障碍。

const CollisionResolver = preload("res://scripts/systems/collision_resolver.gd")
const FPS := 60.0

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
	_test_same_obstacle_head_and_shell()
	_test_two_obstacles_at_once()
	_test_shell_then_head()
	_test_bonk_lock()
	_test_leave_and_recover()
	_test_data_only_obstacle()
	_test_bounce_distance()
	print("STAGE72 COLLISION RESOLVER: "
		+ ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _reset(rects: Array, turtle_pos: Vector2) -> Dictionary:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	GameManager.current_control = "turtle"
	GameManager.oxygen = 7.0
	race.test_disable_hazards = false
	race.hazard_groups = []
	race.hit_groups.clear()
	race.hit_roles.clear()
	race._bonk_streak = 0
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	race._bonk_anim_active = false
	var g := _group("probe", "HIGH_WALL", rects)
	race.hazard_groups = [g]
	race.turtle.reset(turtle_pos)
	race.turtle.speed = 220.0
	race.turtle.base_speed = 220.0
	race.turtle.leap_active = false
	race.turtle.stamina = 180.0
	race.turtle.stamina_exhausted_t = 0.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	return g


func _group(key: String, kind: String, rects: Array,
		identity: String = "probe") -> Dictionary:
	return {
		"group": key, "zone": 1, "kind": kind, "identity": identity,
		"rects": rects, "motion": {}, "hint": "", "action": "", "lesson": "",
		"combo": "", "dual": false, "relay": false,
	}


## 同一障碍：头与壳都在里面 —— 两个接触都要在，co_parts 同时含 head/shell。
func _test_same_obstacle_head_and_shell() -> void:
	_reset([Rect2(1200.0, 150.0, 200.0, 320.0)], Vector2(1330.0, 300.0))
	var contacts: Array = race.turtle_contacts()
	var has_hit := false
	var has_block := false
	var parts: Array = []
	for c in contacts:
		if int(c["type"]) == CollisionResolver.HIT:
			has_hit = true
		if int(c["type"]) == CollisionResolver.BLOCK \
				or int(c["type"]) == CollisionResolver.SLIDE:
			has_block = true
		parts = c["co_parts"]
	_check("same_obstacle_head_and_shell", has_hit and has_block,
		"contacts=%d parts=%s" % [contacts.size(), str(parts)])
	_check("co_parts_keep_both", parts.has("head") and parts.has("shell"),
		"parts=%s" % str(parts))


## 同帧两个障碍：头进墙 A、壳进墙 B —— HIT 与 BLOCK 同时在结果里。
func _test_two_obstacles_at_once() -> void:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.current_control = "turtle"
	race.test_disable_hazards = false
	var a := _group("head_wall", "HIGH_WALL",
		[Rect2(1270.0, 280.0, 40.0, 30.0)])
	var b := _group("shell_wall", "HIGH_WALL",
		[Rect2(1200.0, 312.0, 30.0, 40.0)])
	race.hazard_groups = [a, b]
	race.turtle.reset(Vector2(1245.0, 300.0))
	race.turtle.speed = 0.0
	race.turtle.leap_active = false
	race._bonk_anim_active = false
	var contacts: Array = race.turtle_contacts()
	var hit_key := ""
	var block_key := ""
	for c in contacts:
		if int(c["type"]) == CollisionResolver.HIT:
			hit_key = String(c["key"])
		if int(c["type"]) == CollisionResolver.BLOCK \
				or int(c["type"]) == CollisionResolver.SLIDE:
			block_key = String(c["key"])
	_check("two_obstacles_same_frame",
		hit_key == "head_wall" and block_key == "shell_wall",
		"hit=%s block=%s contacts=%d" % [hit_key, block_key, contacts.size()])


## 壳先接触、头随后接触：先进壳的判定，再往前走一步头进判定。
func _test_shell_then_head() -> void:
	# 低挡（壳层，y 312 以下，头在它上方）+ 前方的墙（头和壳都会碰）。
	var low := _group("low_bar", "HIGH_WALL", [Rect2(1380.0, 312.0, 40.0, 80.0)])
	var wall := _group("front_wall", "HIGH_WALL", [Rect2(1460.0, 240.0, 40.0, 200.0)])
	_reset([], Vector2(1355.0, 300.0))
	race.hazard_groups = [low, wall]
	var c1: Array = race.turtle_contacts()
	_check("shell_only_first", _count(c1, CollisionResolver.BLOCK) == 1
		and _count(c1, CollisionResolver.HIT) == 0,
		"block=%d hit=%d" % [_count(c1, CollisionResolver.BLOCK),
			_count(c1, CollisionResolver.HIT)])
	race.turtle.position.x = 1435.0
	var c2: Array = race.turtle_contacts()
	_check("head_after_shell", _count(c2, CollisionResolver.HIT) == 1,
		"block=%d hit=%d" % [_count(c2, CollisionResolver.BLOCK),
			_count(c2, CollisionResolver.HIT)])


## Q 弹状态锁期间，同一接触不再结算第二次。
func _test_bonk_lock() -> void:
	# 2026-12-01：高墙改成一堵墙（只挡不伤），这里用河蚌验证弹回锁。
	_reset([Rect2(1400.0, 240.0, 60.0, 200.0)], Vector2(1355.0, 300.0))
	race.hazard_groups[0]["kind"] = "DIVE_GATE"
	race._check_hazards()
	var first: int = race._bonk_streak
	race._bonk_lock_t = 0.5
	race._bonk_anim_active = false
	race.hit_groups.clear()
	race._check_hazards()
	_check("bonk_lock_no_double", first >= 1 and race._bonk_streak == first,
		"first=%d second=%d" % [first, race._bonk_streak])


## 顶住之后再走开：不再接触，也不再有 shell_blocked。
func _test_leave_and_recover() -> void:
	_reset([Rect2(1400.0, 86.0, 30.0, 16.0)], Vector2(1370.0, 94.0))
	race._resolve_turtle_solid()
	var blocked_once: bool = race.turtle.shell_blocked
	race.turtle.position.x = 1200.0
	race._resolve_turtle_solid()
	_check("leave_recovers", blocked_once and not race.turtle.shell_blocked,
		"first=%s after=%s x=%.1f" % [str(blocked_once),
			str(race.turtle.shell_blocked), race.turtle.position.x])


## 数据驱动新障碍：只在响应表里加一行，裁决层就能挡/判。
func _test_data_only_obstacle() -> void:
	race.TURTLE_RESPONSE["TEST_SLAB"] = {"response": "block_full",
		"head": true, "body": true}
	var slab := _group("test_slab", "TEST_SLAB",
		[Rect2(1200.0, 150.0, 200.0, 320.0)], "test_slab")
	GameManager.state = GameManager.GameState.RUNNING
	race.test_disable_hazards = false
	race.hazard_groups = [slab]
	race.turtle.reset(Vector2(1330.0, 300.0))
	race.turtle.speed = 220.0
	race.turtle.leap_active = false
	race._bonk_anim_active = false
	var contacts: Array = race.turtle_contacts()
	_check("data_only_hit_and_block",
		_count(contacts, CollisionResolver.HIT) == 1
			and _count(contacts, CollisionResolver.BLOCK) == 1,
		"hit=%d block=%d" % [_count(contacts, CollisionResolver.HIT),
			_count(contacts, CollisionResolver.BLOCK)])
	race.turtle.reset(Vector2(1330.0, 300.0))
	for _i in 30:
		race._resolve_turtle_solid()
	var rect: Rect2 = slab["rects"][0]
	_check("data_only_pushes_out",
		not race.turtle.get_body_rect().intersects(rect),
		"turtle=%s rect=%s" % [str(race.turtle.get_body_rect()), str(rect)])


## 迁移前后 Q 弹距离不变：普通 150、重击 200。
func _test_bounce_distance() -> void:
	_reset([Rect2(1400.0, 240.0, 60.0, 200.0)], Vector2(1355.0, 300.0))
	race._bonk_streak = 0
	race._bounce_cd = 0.0
	race._turtle_contact("probe", "DIVE_GATE", true)
	var light: float = absf(race._bonk_anim_to - race._bonk_anim_from)
	race._bonk_anim_active = false
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	race.turtle.reset(Vector2(1355.0, 300.0))
	race._turtle_contact("probe", "HIGH_WALL", true)
	var heavy: float = absf(race._bonk_anim_to - race._bonk_anim_from)
	_check("bounce_distance", is_equal_approx(light, 150.0)
		and is_equal_approx(heavy, 200.0), "light=%.1f heavy=%.1f" % [light, heavy])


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
