extends Node
var is_runner := false
var race: Node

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
	for i in 10:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	race.test_no_lessons = true
	race.test_no_showtime = false
	GameManager.set_control("rabbit")
	await get_tree().create_timer(0.3).timeout
	Input.action_press("up")
	await get_tree().create_timer(0.06).timeout
	Input.action_release("up")
	await get_tree().create_timer(0.12).timeout
	race._request_showtime()
	print("PROBE air_state=%s active=%s pending=%s" % [
		String(race.rabbit.state), str(race.showtime_active), str(race._showtime_pending)])
	await get_tree().create_timer(1.6).timeout
	print("PROBE after_land state=%s active=%s pending=%s cd=%.2f clear=%s" % [
		String(race.rabbit.state), str(race.showtime_active), str(race._showtime_pending),
		float(race._showtime_cd), str(race._showtime_clear_ahead())])
	var ok: bool = race.showtime_active
	print("PROBE SHOWTIME DEFER: " + ("PASS" if ok else "FAIL"))
	get_tree().quit(0)
