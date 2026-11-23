extends Node
## 制作人观看用：开发窗口，从 shark6 前 1100 px 起跑。
## 不是游戏内入口，也不进入任何菜单；只用于命令行启动后手动试玩。

const LevelData = preload("res://scripts/systems/level_data.gd")

var race: Node
var waiting := false
var _hint: Label


func _ready() -> void:
	GameManager.test_no_best = true
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.current_control = "rabbit"
	race = load("res://scenes/race.tscn").instantiate()
	add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	race.opening_active = false
	race.test_no_finish = true
	race.test_no_lessons = true
	race.test_no_mischief = true
	race.world_end = 999999.0
	# 默认看 shark6 鲨群；--shark8 看 Z3 普通鲨（41 个障碍附近）。
	var shark8 := "--shark8" in OS.get_cmdline_user_args()
	var spec: Dictionary
	var x: float
	if shark8:
		spec = {"group": "shark8", "zone": 3, "kind": "SHARK",
			"x": 44853.1, "w": 70.0, "motion": {"name": "ambush_shark"}}
		x = 44300.0
	else:
		spec = {"group": "shark6", "zone": 3, "kind": "SHARK",
			"x": 34218.9, "w": 70.0, "motion": {"name": "ambush_shark"}}
		x = 34050.0
	race.load_level([LevelData.build_group(spec)], [])

	race.turtle.reset(Vector2(x, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.speed = float(race.current_zone.get("base_speed", 240.0))
	race.turtle.base_speed = race.turtle.speed
	race._update_camera()
	race.queue_redraw()
	# 等 SPACE 开场，方便观看时从同一时刻开始计拍。
	race.set_physics_process(false)
	waiting = true
	# 提示必须放 CanvasLayer，否则会跟着相机跑到世界原点。
	var ui := CanvasLayer.new()
	ui.layer = 80
	add_child(ui)
	_hint = Label.new()
	_hint.text = "SPACE 开始  ·  SHIFT 换人  ·  ↑ 跃起  ·  ↓ 趴低  ·  普通鲨：原地向上冲" if shark8 else "SPACE 开始  ·  SHIFT 换人  ·  ↑ 跃起  ·  ↓ 趴低"
	_hint.position = Vector2(0, 54)
	_hint.size = Vector2(get_viewport().get_visible_rect().size.x, 32)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.add_theme_color_override("font_color", Color(1.0, 0.94, 0.8))
	ui.add_child(_hint)
	_recenter_while_waiting()
	print("SHARK WATCH ready x=%.0f speed=%.0f" % [x, race.turtle.speed])


func _recenter_while_waiting() -> void:
	while waiting:
		race._update_camera()
		race.camera.reset_smoothing()
		race.queue_redraw()
		if _hint != null:
			_hint.size = Vector2(float(get_window().size.x), 32.0)
		await get_tree().create_timer(0.1).timeout


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		print("WATCH KEY ", event.keycode)
		if waiting and event.keycode == KEY_SPACE:
			waiting = false
			if _hint != null:
				_hint.visible = false
			race.set_physics_process(true)
			print("SHARK WATCH start")
			get_viewport().set_input_as_handled()
			if "--verified" in OS.get_cmdline_user_args():
				_capture_loop()
			_debug_loop()


func _debug_loop() -> void:
	var t0 := Time.get_ticks_msec()
	var next := 0.5
	while true:
		var el := (Time.get_ticks_msec() - t0) / 1000.0
		if el < next:
			await get_tree().create_timer(0.02).timeout
			continue
		next += 0.5
		var st: Dictionary = race._shark_pack.get("shark6", {})
		var line := "t=%.1f ctrl=%s acc=%s leap=%s crouch=%s pack=%s" % [el,
			GameManager.current_control, GameManager.accident_state,
			str(race.turtle.leap_active),
			str(race.rabbit.state == "CROUCHING"), String(st.get("phase", "-"))]
		for a in race._pack_actors:
			line += " %s:%s/%s" % [String(a.get("mode", "")),
				String(a.get("phase", "")), str(a.get("dodged", false))]
		print("PACKDBG " + line)
		if el > 26.0:
			break


func _capture_loop() -> void:
	var dir := ProjectSettings.globalize_path("res://docs/reports/longrun/sharkwatch/verified")
	DirAccess.make_dir_recursive_absolute(dir)
	var t0 := Time.get_ticks_msec()
	for at in [1.45, 2.45, 4.95, 6.05, 8.35, 9.45]:
		var wait := int(at * 1000.0) - (Time.get_ticks_msec() - t0)
		if wait > 0:
			await get_tree().create_timer(wait / 1000.0).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png(dir.path_join("t%.2f.png" % at))
		print("SHARK WATCH shot %.2f" % at)
