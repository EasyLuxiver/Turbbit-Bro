extends Node
## PHASE4：走神姿态截图与只读断言。只改绘制，不改真实位置。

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
	race.test_disable_hazards = true
	race.load_level([], [])
	race.turtle.reset(Vector2(900.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	var pos_before: Vector2 = race.rabbit.position
	race._sleep = {"rabbit": 45.0, "turtle": 45.0}
	race.queue_redraw()
	await get_tree().process_frame
	await _capture("sleep_pose_45")
	race._sleep = {"rabbit": 62.0, "turtle": 62.0}
	race.queue_redraw()
	await get_tree().process_frame
	await _capture("sleep_pose_62")
	race._sleep = {"rabbit": 85.0, "turtle": 85.0}
	race.queue_redraw()
	await get_tree().process_frame
	await _capture("sleep_pose_85")
	# 2026-11-19 归类 B（测试基础设施）：sway 是 wall-clock 正弦，
	# 单帧采样可能正好过零。改成采一段时间取峰值，结果确定。
	var sway_max := 0.0
	for i in 40:
		await get_tree().process_frame
		sway_max = maxf(sway_max, absf(race.sleep_sway_px("rabbit")))
	_check("sleep_sway_visible", sway_max > 4.0,
		"sway_max=%.2f" % sway_max)
	_check("sleep_pose_draw_only", race.rabbit.position.is_equal_approx(pos_before),
		"before=%s after=%s" % [str(pos_before), str(race.rabbit.position)])
	_check("sleep_pose_thresholds", race.sleep_pose_progress("rabbit") > 0.5
		and race.sleep_body_tilt("turtle") > 0.0
		and race.sleep_ear_droop("rabbit") > 0.0,
		"progress=%.2f tilt=%.2f ear=%.2f" % [
			race.sleep_pose_progress("rabbit"),
			race.sleep_body_tilt("turtle"),
			race.sleep_ear_droop("rabbit")])
	print("STAGE66 SLEEP POSE: "
		+ ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	img.save_png("%s/%s.png" % [dir, name])
	print("CAPTURE " + name)


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("  ok   " + name + "  " + detail)
	else:
		failures.append(name)
		print("  FAIL " + name + "  " + detail)
