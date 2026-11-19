extends Node
## Z1 海鸟领域 / Z3 横向鲨鱼：数量、样式、横扫位移与预警时长的实测。

const LevelData = preload("res://scripts/systems/level_data.gd")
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
	race.load_level(LevelData.groups(), LevelData.boost_lanes())
	_test_z1_birds()
	_test_z3_sharks()
	_test_lunge_motion()
	print("STAGE76 ZONE DIRECTION: "
		+ ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_z1_birds() -> void:
	var birds := 0
	var others := 0
	for g in LevelData.groups():
		if int(g["zone"]) != 1:
			continue
		if String(g["kind"]) == "LOW_BIRD":
			birds += 1
		else:
			others += 1
	_check("z1_bird_count", birds == 3, "birds=%d others=%d" % [birds, others])
	# 高墙/闸门教学必须还在。
	var has_wall := false
	var has_gate := false
	for g in LevelData.groups():
		if int(g["zone"]) != 1:
			continue
		if String(g["group"]) == "wall1":
			has_wall = String(g["kind"]) == "HIGH_WALL"
		if String(g["group"]) == "gate1":
			has_gate = String(g["kind"]) == "DIVE_GATE"
	_check("z1_lessons_kept", has_wall and has_gate,
		"wall=%s gate=%s" % [str(has_wall), str(has_gate)])


func _test_z3_sharks() -> void:
	var sharks: Array = []
	for g in LevelData.groups():
		if int(g["zone"]) == 3 and String(g["kind"]) == "SHARK":
			sharks.append(g)
	_check("z3_shark_count", sharks.size() == 3, "sharks=%d" % sharks.size())
	var lunge := 0
	var fastest := 9.0
	for g in sharks:
		var m: Dictionary = g.get("motion", {})
		if String(m.get("style", "")) == "lunge":
			lunge += 1
			fastest = minf(fastest, float(m.get("warn", 9.0)))
	_check("z3_has_lunge", lunge == 2, "lunge=%d" % lunge)
	_check("z3_fast_warning", fastest <= 0.42, "fastest=%.2f" % fastest)


## 横向鲨：预警后判定框沿 x 扫过赛道，而不是只上下冲。
func _test_lunge_motion() -> void:
	var g := _group("shark8")
	if g.is_empty():
		_check("lunge_group", false, "shark8 missing")
		return
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race.turtle.reset(Vector2(race._group_start(g) - 120.0, race.surface_ref()))
	race.turtle.speed = 220.0
	race.turtle.base_speed = 220.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.reset_ambush_states("DOWN")
	race._ambush["shark8"] = {"phase": "TELEGRAPH", "t": 0.0}
	var warned := false
	var lunged := false
	var min_x := 9.0e9
	var max_x := -9.0e9
	for i in 180:
		race._update_ambush_sharks(1.0 / FPS)
		var phase := String(race._ambush.get("shark8", {}).get("phase", ""))
		warned = warned or phase == "TELEGRAPH"
		lunged = lunged or phase == "LUNGE"
		var off: Vector2 = race.hazard_offset(g)
		min_x = minf(min_x, off.x)
		max_x = maxf(max_x, off.x)
	_check("lunge_sweeps_x", warned and lunged
		and max_x >= 400.0 and min_x <= -300.0,
		"warned=%s lunged=%s x %.0f..%.0f" % [str(warned), str(lunged),
			min_x, max_x])


func _group(key: String) -> Dictionary:
	for g in race.hazard_groups:
		if String(g.get("group", "")) == key:
			return g
	return {}


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("  ok   " + name + "  " + detail)
	else:
		failures.append(name)
		print("  FAIL " + name + "  " + detail)
