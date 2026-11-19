extends Node
## PHASE3：全障碍碰撞恶意矩阵。只测真实方法，不改碰撞规则。

const LevelData = preload("res://scripts/systems/level_data.gd")
const KINDS := ["LOW_BEAM", "LOW_BIRD", "SURFACE_ROCK", "DIVE_GATE",
	"FLOATING_LOG", "HIGH_WALL", "SHARK"]
const TURTLE_SOLID := ["SURFACE_ROCK", "DIVE_GATE", "FLOATING_LOG", "HIGH_WALL"]
const RABBIT_SOLID := ["SURFACE_ROCK", "DIVE_GATE", "HIGH_WALL"]
const RABBIT_HITS := ["LOW_BEAM", "LOW_BIRD", "SURFACE_ROCK", "FLOATING_LOG",
	"HIGH_WALL"]
const TURTLE_HITS := ["LOW_BEAM", "SURFACE_ROCK", "DIVE_GATE",
	"FLOATING_LOG", "HIGH_WALL", "SHARK"]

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
	race.test_disable_hazards = false
	race.test_no_mischief = true
	race.test_collision_trace = true
	for kind in KINDS:
		_test_kind(kind)
	_test_shell_vs_head()
	print("STAGE70 COLLISION MATRIX: "
		+ ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _base(kind: String) -> Dictionary:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	GameManager.accident_count = 0
	GameManager.current_control = "turtle"
	GameManager.oxygen = 7.0
	race.hazard_cooldown = 0.0
	race._bonk_streak = 0
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	race._bonk_anim_active = false
	race.hit_groups.clear()
	race.hit_roles.clear()
	race.passed_groups.clear()
	race.collision_trace.clear()
	var g: Dictionary = LevelData.build_group({"group": "matrix_" + kind,
		"zone": 1, "kind": kind, "x": 1200.0, "w": 180.0})
	race.load_level([g], [])
	race.hazard_groups = [g]
	race.turtle.reset(Vector2(850.0, race.surface_ref()))
	race.turtle.speed = 220.0
	race.turtle.base_speed = 220.0
	race.turtle.leap_active = false
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	return g


func _test_shell_vs_head() -> void:
	# 壳在后面蹭到墙：只顶住，不弹、不记 BONK。
	_base("HIGH_WALL")
	var wall: Dictionary = LevelData.build_group({"group": "shell_wall", "zone": 1,
		"kind": "HIGH_WALL", "x": 1150.0, "w": 30.0})
	race.load_level([wall], [])
	race.hazard_groups = [wall]
	race.turtle.reset(Vector2(1155.0, race.surface_ref()))
	race.turtle.speed = 220.0
	race._bonk_streak = 0
	race._bonk_anim_active = false
	for i in 10:
		race._resolve_turtle_solid()
	_check("shell_only_no_bonk", race._bonk_streak == 0
		and not race._bonk_anim_active,
		"streak=%d bonk=%s x=%.1f" % [race._bonk_streak,
			str(race._bonk_anim_active), race.turtle.position.x])
	# 头进入墙：触发正常头部弹回。
	var wall2: Dictionary = LevelData.build_group({"group": "head_wall", "zone": 1,
		"kind": "HIGH_WALL", "x": 1200.0, "w": 30.0})
	race.load_level([wall2], [])
	race.hazard_groups = [wall2]
	race.turtle.reset(Vector2(1160.0, race.surface_ref()))
	race.turtle.speed = 220.0
	race._bonk_streak = 0
	race._bonk_anim_active = false
	race._bounce_cd = 0.0
	race._check_hazards()
	_check("head_hit_bounces", race._bonk_streak >= 1 or race._bonk_anim_active,
		"streak=%d bonk=%s" % [race._bonk_streak,
			str(race._bonk_anim_active)])
	# 高墙：按住 ↓ 在深处按跳，也应先浮上来再跃起，不能静默失败。
	race.turtle.reset(Vector2(1000.0, 450.0))
	race.turtle.speed = 220.0
	race.turtle.request_leap()
	for i in 150:
		race.turtle.tick(1.0 / 60.0, true, false, 1.0, false, 220.0)
	_check("pending_leap_from_depth", race.turtle.leap_count > 0,
		"leap_count=%d y=%.1f pending=%s" % [race.turtle.leap_count,
			race.turtle.position.y, str(race.turtle.leap_pending)])


func _test_kind(kind: String) -> void:
	var g := _base(kind)
	var rect: Rect2 = g["rects"][0]
	# 1) 实心障碍：从内部压进去，推出后不能相交。
	if kind in TURTLE_SOLID:
		race.turtle.reset(rect.get_center())
		race._resolve_turtle_solid()
		_check("%s turtle_internal_clear" % kind,
			not race.turtle.get_body_rect().intersects(rect),
			"turtle=%s rect=%s" % [str(race.turtle.get_body_rect()), str(rect)])
	if kind in RABBIT_SOLID:
		race.rabbit.reset()
		race.rabbit.position = rect.get_center()
		race.rabbit.state = "FALLING"
		race.rabbit.velocity = Vector2.ZERO
		race._resolve_rabbit_solid()
		_check("%s rabbit_internal_clear" % kind,
			not race.rabbit.get_body_rect().intersects(rect),
			"rabbit=%s rect=%s" % [str(race.rabbit.get_body_rect()), str(rect)])
		for dir in ["left", "right", "top", "bottom"]:
			_base(kind)
			var g2: Dictionary = race.hazard_groups[0]
			var r2: Rect2 = g2["rects"][0]
			race.rabbit.reset()
			race.rabbit.state = "FALLING"
			race.rabbit.velocity = Vector2.ZERO
			race.rabbit.position = _edge_pos(r2, dir)
			race._resolve_rabbit_solid()
			_check("%s rabbit_%s_clear" % [kind, dir],
				not race.rabbit.get_body_rect().intersects(r2),
				"rabbit=%s rect=%s" % [str(race.rabbit.get_body_rect()), str(r2)])

	if kind in TURTLE_SOLID:
		for dir in ["left", "right", "top", "bottom"]:
			_base(kind)
			var g3: Dictionary = race.hazard_groups[0]
			var r3: Rect2 = g3["rects"][0]
			race.turtle.reset(_edge_pos(r3, dir))
			race._resolve_turtle_solid()
			_check("%s turtle_%s_clear" % [kind, dir],
				not race.turtle.get_body_rect().intersects(r3),
				"turtle=%s rect=%s" % [str(race.turtle.get_body_rect()), str(r3)])

	# 2) 每个角色至少有一个可触发的命中路径，不允许 hit_groups 静默。
	if kind in RABBIT_HITS:
		_base(kind)
		rect = race.hazard_groups[0]["rects"][0]
		_place_rabbit_hit(kind, rect)
		race._check_hazards()
		var rabbit_hit: bool = race.hit_groups.has("matrix_" + kind) \
			or GameManager.accident_state != "NONE"
		_check("%s rabbit_hit_readable" % kind, rabbit_hit,
			"hit_groups=%s accident=%s" % [str(race.hit_groups.keys()),
				GameManager.accident_state])

	if kind in TURTLE_HITS:
		_base(kind)
		rect = race.hazard_groups[0]["rects"][0]
		_place_turtle_hit(kind, rect)
		race._check_hazards()
		var turtle_hit: bool = race.hit_groups.has("matrix_" + kind) \
			or GameManager.accident_state != "NONE"
		_check("%s turtle_hit_readable" % kind, turtle_hit,
			"hit_groups=%s accident=%s" % [str(race.hit_groups.keys()),
				GameManager.accident_state])


func _place_rabbit_hit(kind: String, rect: Rect2) -> void:
	if kind == "SURFACE_ROCK":
		# 不放在顶面吸附带里；从石体内部触发侧/底命中。
		race.rabbit.position = Vector2(rect.get_center().x, rect.end.y - 10.0)
	else:
		race.rabbit.position = rect.get_center()
	race.rabbit.velocity = Vector2(0.0, 80.0)
	race.rabbit.state = "FALLING" if kind in ["SURFACE_ROCK", "DIVE_GATE",
		"HIGH_WALL"] else "RIDING"
	if kind in ["LOW_BEAM", "LOW_BIRD"]:
		race.rabbit.state = "RIDING"
	if kind == "LOW_BIRD":
		# 海鸟只在 DIVE 相位有攻击体；把乌龟放到判定带前 120 px。
		race.turtle.position.x = rect.position.x - 120.0


func _place_turtle_hit(kind: String, rect: Rect2) -> void:
	race.turtle.reset(rect.get_center())
	race.turtle.speed = 220.0
	race.turtle.leap_active = kind in ["LOW_BEAM", "SURFACE_ROCK"]
	GameManager.current_control = "turtle"


func _edge_pos(rect: Rect2, dir: String) -> Vector2:
	var c := rect.get_center()
	match dir:
		"left":
			return Vector2(rect.position.x + 10.0, c.y)
		"right":
			return Vector2(rect.end.x - 10.0, c.y)
		"top":
			return Vector2(c.x, rect.position.y + 10.0)
		"bottom":
			return Vector2(c.x, rect.end.y - 10.0)
	return c


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("  ok   " + name + "  " + detail)
	else:
		failures.append(name)
		print("  FAIL " + name + "  " + detail)
