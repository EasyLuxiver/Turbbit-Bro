extends Node
## 2026-12-01（制作人）：河豚群“黑色方块”取证——撞一次，按固定时间抓 6 帧。
const OUT := "res://screenshots/_probe/gang_black"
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
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race._cameo_done = true
	race._wizard_beat_done = true
	race._rice_hint_done = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var start_x := 16000.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--x="):
			start_x = float(a.substr(4))
	race.turtle.reset(Vector2(start_x, race.surface_ref()))
	race.turtle.base_speed = 238.0
	race.turtle.speed = 238.0
	race.mount.reset()
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.mark_riding()
	race._update_camera()
	var marks := [0.2, 0.8, 1.4, 2.0, 2.6, 3.2, 3.8, 4.4]
	var mi := 0
	var t := 0.0
	while t < 5.0 and mi < marks.size():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if t >= float(marks[mi]):
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path(OUT).path_join(
				"g%02d_%.2f.png" % [frames, t]))
			frames += 1
			mi += 1
	print("GANG SHOT frames=", frames, " x=", race.turtle.position.x,
		" hit=", race.get("_gang_hit_once"))
	get_tree().quit(0)
