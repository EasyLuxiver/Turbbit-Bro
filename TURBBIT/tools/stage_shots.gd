extends Node
## 抓取 Z1/Z2/Z3 的实机画面，给美术参考。只读场景，不改参数。
## 用法：godot --resolution 1920x1080 res://tools/stage_shots.tscn

var is_runner := false
const OUT := "res://docs/art-reference-2026-11-23"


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
	race.test_no_lessons = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var shots := [["07-z1", 1200.0], ["08-z2", 15500.0], ["09-z3", 38500.0],
		["10-wall", 6300.0], ["11-puffer", 3000.0]]
	for sh in shots:
		var x: float = sh[1]
		race.turtle.reset(Vector2(x, race.surface_ref()))
		race.turtle.base_speed = 220.0
		race.turtle.speed = 220.0
		race.rabbit.reset()
		race.rabbit.attach(race.turtle.get_mount_point())
		race.mount.reset()
		race.mount.mark_riding()
		race._update_zone()
		race._update_camera()
		race.queue_redraw()
		for i in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(
			ProjectSettings.globalize_path(OUT).path_join(String(sh[0]) + ".png"))
		print("STAGE SHOT ", sh[0])
	get_tree().quit(0)
