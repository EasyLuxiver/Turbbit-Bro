extends Node
## 真实窗口救援彩排：兔子在水里先沉，按 SPACE 后乌龟追到才抬。
## 截图：screenshots/stage61_rescue_before.png / after.png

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
	Locale.set_language("zh")
	GameManager.start_race()
	for i in 8:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_disable_hazards = true
	race.test_no_finish = true
	race.test_no_lessons = true
	race.load_level([], [])
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "RABBIT_WATER"
	GameManager.current_control = "turtle"
	GameManager.oxygen = 8.0
	race.turtle.reset(Vector2(900.0, race.surface_ref()))
	race.turtle.speed = 220.0
	race.turtle.base_speed = 220.0
	race.rabbit.reset()
	race.rabbit.position = race.turtle.get_mount_point() + Vector2(300.0, 120.0)
	race.rabbit.velocity = Vector2.ZERO
	race.rabbit.state = "FALLING_WATER"
	race.mount.reset()
	race.mount.mark_rescue_active(3.2)
	race.rescue_prev_pos = race.rabbit.position
	race.rescue_last_result = ""
	race.turtle.catch_target_y = -1.0
	race._catch_active = false
	race._catch_t = 0.0

	print("BEFORE rabbit=%s turtle=%s mount=%s" % [str(race.rabbit.position),
		str(race.turtle.position), str(race.mount.state)])
	await _capture("stage61_rescue_before")
	var y0: float = race.rabbit.position.y
	Input.action_press("pop")
	var caught := false
	var early_lift := false
	var prev_y := y0
	for i in 150:
		race._physics_process(1.0 / 60.0)
		if race.rabbit.position.y < prev_y - 0.5:
			early_lift = true
		prev_y = race.rabbit.position.y
		if String(race.rescue_last_result) == "caught":
			caught = true
			break
	Input.action_release("pop")
	for i in 20:
		race._physics_process(1.0 / 60.0)
	await _capture("stage61_rescue_after")
	_check("window_rescue_caught", caught,
		"result=%s mount=%s" % [String(race.rescue_last_result),
			String(race.mount.state)])
	_check("window_rescue_no_early_lift", not early_lift,
		"y=%.1f -> %.1f" % [y0, race.rabbit.position.y])
	print("STAGE61 WINDOW RESCUE: "
		+ ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _capture(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("CAPTURE " + name)


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("  ok   " + name + "  " + detail)
	else:
		failures.append(name)
		print("  FAIL " + name + "  " + detail)
