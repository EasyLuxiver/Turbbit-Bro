extends Node
## 暴躁河豚黑帮取证：把乌龟放到 gang1 前面，正常开过去撞一次，抓帧做 GIF。
const OUT := "res://screenshots/gang_frames"
var is_runner := false
var race: Node
var frames := 0


func _ready() -> void:
	if not is_runner:
		var r := Node.new()
		r.set_script(get_script())
		r.set("is_runner", true)
		get_tree().root.add_child.call_deferred(r)
		return
	await get_tree().process_frame
	await _run()


func _run() -> void:
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 6:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.opening_active = false
	race.test_no_finish = true
	race.test_no_lessons = true
	race.test_no_mischief = true
	race.test_no_showtime = true
	race.test_disable_hazards = false
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	race.turtle.reset(Vector2(16000.0, race.surface_ref()))
	race.turtle.base_speed = 238.0
	race.turtle.speed = 238.0
	race.mount.reset()
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.mark_riding()
	race._update_camera()
	var t := 0.0
	var next_cap := 0.0
	while t < 6.0:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		t += dt
		if t >= next_cap:
			next_cap += 0.08
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path(OUT).path_join(
				"f%03d.png" % frames))
			frames += 1
	print("GANG FRAMES ", frames, " turtle_x=", race.turtle.position.x,
		" gang_sink=", race.get("_gang_sink"))
	get_tree().quit(0)
