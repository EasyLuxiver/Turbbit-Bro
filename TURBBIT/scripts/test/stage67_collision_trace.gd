extends Node
## PHASE5：碰撞追踪只在专项测试/调试模式开启，字段完整，不改变判定。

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
	race.test_disable_hazards = false
	var gate: Dictionary = LevelData.build_group({"group": "trace_gate", "zone": 1,
		"kind": "DIVE_GATE", "x": 1200.0, "w": 180.0})
	race.load_level([gate], [])
	race.hazard_groups = [gate]
	race.turtle.reset(Vector2(900.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._bonk_streak = 0
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	race._bonk_anim_active = false
	race.test_collision_trace = true
	race.collision_trace.clear()
	# 兔子从右侧进入闸体，触发候选碰撞 + 实体推出。
	race.rabbit.position = Vector2(1360.0, 260.0)
	race.rabbit.velocity = Vector2(-40.0, 0.0)
	race.rabbit.state = "FALLING"
	race._resolve_rabbit_solid()
	var entries: Array = race.collision_trace.duplicate(true)
	_check("trace_generated", not entries.is_empty(),
		"entries=%d" % entries.size())
	var required := ["stage", "group", "kind", "hazard_rect", "rabbit_rect",
		"turtle_rect", "bonk_anim", "bonk_lock", "bounce_cd", "hitstop",
		"rabbit_pos", "turtle_pos"]
	var fields_ok := true
	for e in entries:
		for k in required:
			if not e.has(k):
				fields_ok = false
	_check("trace_fields", fields_ok, "checked=%d" % entries.size())
	var count: int = race.collision_trace.size()
	race.test_collision_trace = false
	race.rabbit.position = Vector2(1360.0, 260.0)
	race._resolve_rabbit_solid()
	_check("trace_off_by_default", race.collision_trace.size() == count,
		"before=%d after=%d" % [count, race.collision_trace.size()])
	print("STAGE67 COLLISION TRACE: "
		+ ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("  ok   " + name + "  " + detail)
	else:
		failures.append(name)
		print("  FAIL " + name + "  " + detail)
