extends Node
## 合拍 flow 与失控 SHIFT 惩罚的契约测试。
const LevelData = preload("res://scripts/systems/level_data.gd")
var is_runner := false
var race: Node


func _ready() -> void:
	if not is_runner:
		var r := Node.new()
		r.set_script(get_script())
		r.set("is_runner", true)
		get_tree().root.add_child.call_deferred(r)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await _run()


func _run() -> void:
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 8:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	race.test_no_lessons = true
	race.load_level([], [])

	var ok := true
	# 失控惩罚：锁内按键排队，解锁后补发；不是直接吞掉。
	GameManager.current_control = "rabbit"
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.shift_lock_t = 0.80
	GameManager.shift_queued = false
	GameManager.toggle_control()
	ok = _check("penalty_queues", GameManager.shift_queued == true,
		"queued=%s control=%s" % [str(GameManager.shift_queued), GameManager.current_control]) and ok
	GameManager.tick_shift_lock(0.81)
	ok = _check("penalty_releases_queued", GameManager.current_control == "turtle"
		and GameManager.shift_queued == false,
		"control=%s queued=%s" % [GameManager.current_control, str(GameManager.shift_queued)]) and ok

	# 合拍 flow：清 SHIFT 锁、提高响应、给少量速度；结束后全部恢复。
	GameManager.current_control = "rabbit"
	GameManager.shift_lock_t = 0.8
	race.start_showtime()
	for i in 3:
		await get_tree().process_frame
	ok = _check("flow_started", race._flow_t > 0.0
		and GameManager.flow_shift_free
		and race.turtle.flow_response > 1.0
		and race.turtle.flow_speed_scale > 1.0,
		"t=%.2f free=%s resp=%.2f speed=%.2f" % [race._flow_t,
			str(GameManager.flow_shift_free), race.turtle.flow_response,
			race.turtle.flow_speed_scale]) and ok
	ok = _check("flow_clears_shift_lock", GameManager.shift_lock_t <= 0.01,
		"lock=%.2f" % GameManager.shift_lock_t) and ok
	# FEEL-ZOOM：合拍期间镜头推到 1.04；结束后回到 1.0。
	race.turtle.speed = 220.0
	for i in 24:
		await get_tree().process_frame
	var zoom_flow: float = race._camera_zoom
	ok = _check("zoom_flow_in", zoom_flow > 1.02,
		"zoom=%.3f" % zoom_flow) and ok
	ok = _check("air_max_default", is_equal_approx(race.rabbit.air_max, 165.0),
		"air_max=%.1f" % race.rabbit.air_max) and ok
	race._tick_flow(5.0)
	for i in 30:
		await get_tree().process_frame
	var zoom_rest: float = race._camera_zoom
	ok = _check("zoom_rest_out", zoom_rest < 1.01,
		"zoom=%.3f" % zoom_rest) and ok
	race._tick_flow(5.0)
	ok = _check("flow_ends", race._flow_t <= 0.0
		and not GameManager.flow_shift_free
		and race.turtle.flow_response == 1.0
		and race.turtle.flow_speed_scale == 1.0,
		"t=%.2f free=%s resp=%.2f speed=%.2f" % [race._flow_t,
			str(GameManager.flow_shift_free), race.turtle.flow_response,
			race.turtle.flow_speed_scale]) and ok
	print("FLOW/PENALTY: " + ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)


func _check(name: String, pass_condition: bool, detail: String) -> bool:
	print("  %s: %s (%s)" % [name, "PASS" if pass_condition else "FAIL", detail])
	return pass_condition
