extends Node
## 临时诊断：Z3 水面那条竖边是哪一层画出来的。
## 逐层置空后截图，哪张图里竖边消失就锁定那一层。只读不写，不改任何参数。

const OUT := "res://screenshots/_waterprobe"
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
	for i in 5:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_no_finish = true
	race.test_no_lessons = true
	race.test_no_mischief = true
	race.test_no_showtime = true
	race.test_disable_hazards = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))

	_setup_at(36600.0)
	await _step(20)
	await _shot("a_full.png")

	var keep: Texture2D = race._art_water_z3_tex
	race._art_water_z3_tex = null
	await _step(2)
	await _shot("b_no_water_body.png")
	race._art_water_z3_tex = keep

	var keep2: Texture2D = race._art_pano_z3_tex
	race._art_pano_z3_tex = null
	await _step(2)
	await _shot("c_no_pano.png")
	race._art_pano_z3_tex = keep2

	var keep3: Texture2D = race._art_wl_z3_tex
	race._art_wl_z3_tex = null
	await _step(2)
	await _shot("d_no_waterline.png")
	race._art_wl_z3_tex = keep3

	print("WATERPROBE done")
	get_tree().quit(0)


func _setup_at(x: float) -> void:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	GameManager.current_control = "rabbit"
	race.turtle.reset(Vector2(x, race.surface_ref()))
	race.turtle.base_speed = 0.0
	race.turtle.speed = 0.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.camera.position = Vector2(x, 300.0)
	race.queue_redraw()


func _step(n: int) -> void:
	for i in n:
		race._physics_process(1.0 / 60.0)
		race.queue_redraw()
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		ProjectSettings.globalize_path(OUT).path_join(name))
