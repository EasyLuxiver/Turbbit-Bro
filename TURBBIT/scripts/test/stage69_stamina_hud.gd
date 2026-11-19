extends Node
## PHASE2：力竭 HUD 窗口截图。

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
	for i in 5:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	race.load_level([], [])
	race.turtle.reset(Vector2(900.0, race.surface_ref()))
	GameManager.current_control = "turtle"
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.stamina = 35.0
	race.turtle.stamina_exhausted_t = 0.0
	race.queue_redraw()
	await _capture("stamina_35")
	race.turtle.stamina = 180.0
	race.turtle.stamina_recovering = false
	race.turtle.stamina_requires_release = false
	race.queue_redraw()
	await _capture("stamina_full")
	race.turtle.stamina = 0.0
	race.turtle.stamina_exhausted_t = 1.5
	race.queue_redraw()
	await _capture("stamina_empty")
	race.turtle.stamina_requires_release = true
	Input.action_press("down")
	race.queue_redraw()
	await _capture("stamina_release")
	Input.action_release("down")
	race.queue_redraw()
	await _capture("stamina_recovering")
	print("STAGE69 STAMINA HUD: PASS")
	get_tree().quit(0)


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
