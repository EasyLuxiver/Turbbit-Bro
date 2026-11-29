extends Node
## 临时检查用：把镜头放到指定障碍前抓一张图（不参与正式游戏）。

var is_runner := false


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
	var shots := [
		["bird2", 8280.0, "probe_bird.png"],
		["wall1", 6515.0, "probe_wall.png"],
		["gate1", 2400.0, "probe_clam.png"],
		["log3", 24241.2, "probe_log.png"],
	]
	var out := ProjectSettings.globalize_path("res://screenshots")
	for shot in shots:
		var x: float = shot[1]
		race.turtle.reset(Vector2(x - 420.0, race.surface_ref()))
		race.turtle.base_speed = 0.0
		race.turtle.speed = 0.0
		race.rabbit.reset()
		race.rabbit.attach(race.turtle.get_mount_point())
		race.mount.reset()
		race.mount.mark_riding()
		race._update_zone()
		race._update_camera()
		for f in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(
			out.path_join(String(shot[2])))
		print("SHOT ", shot[2])
	# 兔子进水后的氧气气泡。
	race.turtle.reset(Vector2(3300.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	GameManager.set_control("rabbit")
	race._trigger_accident("RABBIT_WATER")
	await get_tree().create_timer(1.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		out.path_join("probe_oxygen.png"))
	print("SHOT probe_oxygen.png")
	# 兔子下蹲整身图
	GameManager.accident_state = "NONE"
	race.rabbit_stun = 0.0
	race.mount.reset()
	race.mount.mark_riding()
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	GameManager.set_control("rabbit")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_DOWN
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().create_timer(0.5).timeout
	print("DBG crouch control=", GameManager.current_control, " state=", race.rabbit.state, " down=", Input.is_action_pressed("down"))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		out.path_join("probe_crouch.png"))
	var rel := InputEventKey.new()
	rel.physical_keycode = KEY_DOWN
	rel.pressed = false
	Input.parse_input_event(rel)
	print("SHOT probe_crouch.png")
	# 被撞整身图
	race.rabbit_stun = 1.2
	await get_tree().create_timer(0.35).timeout
	print("DBG hit state=", race.rabbit.state, " mount=", race.mount.state, " stun=", race.rabbit_stun)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		out.path_join("probe_hit.png"))
	print("SHOT probe_hit.png")
	# 兔子起跳帧（给制作人看）
	GameManager.accident_state = "NONE"
	race.rabbit_stun = 0.0
	race.mount.reset()
	race.mount.mark_riding()
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	GameManager.set_control("rabbit")
	var jdir := ProjectSettings.globalize_path("res://screenshots/jump_gif")
	DirAccess.make_dir_recursive_absolute(jdir)
	var eu := InputEventKey.new()
	eu.physical_keycode = KEY_UP
	eu.pressed = true
	Input.parse_input_event(eu)
	await get_tree().create_timer(0.05).timeout
	var ed := InputEventKey.new()
	ed.physical_keycode = KEY_UP
	ed.pressed = false
	Input.parse_input_event(ed)
	for i in 32:
		await get_tree().create_timer(0.04).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(
			jdir.path_join("jump_%02d.png" % i))
	print("JUMP FRAMES 32")
	get_tree().quit(0)
