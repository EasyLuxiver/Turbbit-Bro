extends Node
## Z1 固定机位截图，用于前后对照；只读场景，不改参数。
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
	race.turtle.reset(Vector2(1200.0, race.surface_ref()))
	race.turtle.base_speed = 220.0
	race.turtle.speed = 220.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._update_camera()
	for i in 12:
		await get_tree().process_frame
	race._update_camera()
	race.queue_redraw()
	await RenderingServer.frame_post_draw
	var path := "D:/GAMESTUDIO/TURBBIT/docs/reports/z1-contrast/z1-shot.png"
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--shot="):
			path = String(a).substr(7)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	get_viewport().get_texture().get_image().save_png(path)
	print("Z1 SHOT ", path)
	get_tree().quit(0)
