extends Node
## 待机动画取证：近景截 96 帧（24 fps × 4 s），交给 tools/make_idle_gif.py 合成 GIF。
## 用法：godot --resolution 1280x720 res://tools/idle_showcase.tscn

var is_runner := false
const OUT := "res://screenshots/idle_frames"
const FRAMES := 96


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
	for i in 12:
		await get_tree().process_frame
	var race: Node = get_tree().current_scene
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	race.test_no_lessons = true
	if race._hud_layer != null:
		race._hud_layer.visible = false
	race.turtle.reset(Vector2(1200.0, race.surface_ref()))
	race.turtle.base_speed = 0.0
	race.turtle.speed = 0.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	var dir := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		if String(f).ends_with(".png"):
			DirAccess.remove_absolute(dir.path_join(f))
	for i in FRAMES:
		await get_tree().create_timer(1.0 / 24.0).timeout
		race.camera.zoom = Vector2(2.6, 2.6)
		race.camera.position = race.turtle.position + Vector2(26.0, -26.0)
		race.queue_redraw()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(
			dir.path_join("idle_%03d.png" % i))
	print("IDLE FRAMES done ", FRAMES)
	get_tree().quit(0)
