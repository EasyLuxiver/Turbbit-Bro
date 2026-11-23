extends Node
## 九项修复的数值/画面探针：不读图，直接对渲染结果做像素统计。
## 1) 水面在 1 s 内是否真的移动；2) Z3 水线上下是否有对比；
## 3) 章鱼触手是否覆盖屏幕下半；4) 描边/HUD 切换是否有输出。

const LevelData = preload("res://scripts/systems/level_data.gd")
const FPS := 60.0
const OUT_DIR := "res://screenshots/nine_probe"

var is_runner := false
var race: Node
var failures: Array[String] = []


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
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(OUT_DIR))

	await _water_case(700.0, "z1")
	await _water_case(36600.0, "z3")
	await _octopus_case()
	await _shadow_case()
	await _highlight_case()
	await _idle_case()
	print("NINE PROBE: " + ("PASS" if failures.is_empty() else "FAIL") + " " + str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)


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


func _step_frames(n: int) -> void:
	for i in n:
		race._physics_process(1.0 / FPS)
		race.queue_redraw()
		await get_tree().process_frame


func _shot(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT_DIR).path_join(name))
	return img


func _water_case(x: float, tag: String) -> void:
	_setup_at(x)
	if tag == "z1":
		race.hazard_groups = []
	await _step_frames(20)
	var a := await _shot("water_%s_a.png" % tag)
	# 物理仍被我们手动步进；让真实时间走 1.0 s，水面高光/浪线应移动。
	await get_tree().create_timer(1.0).timeout
	await _step_frames(4)
	var b := await _shot("water_%s_b.png" % tag)
	var diff := _region_diff(a, b, Rect2i(200, 340, 1200, 360))
	print("WATER_%s_DIFF %.2f" % [tag.to_upper(), diff])
	if diff < 0.35:
		failures.append("water_%s_static_diff=%.2f" % [tag, diff])
	var sky := _region_avg(a, Rect2i(200, 220, 1200, 60))
	var water := _region_avg(a, Rect2i(200, 340, 1200, 60))
	var d := absf(sky.r - water.r) + absf(sky.g - water.g) + absf(sky.b - water.b)
	print("WATERLINE_%s sky=(%.0f,%.0f,%.0f) water=(%.0f,%.0f,%.0f) delta=%.2f" % [
		tag.to_upper(), sky.r * 255.0, sky.g * 255.0, sky.b * 255.0,
		water.r * 255.0, water.g * 255.0, water.b * 255.0, d * 255.0])
	if tag == "z3" and d * 255.0 < 18.0:
		failures.append("z3_waterline_delta=%.1f" % (d * 255.0))


func _octopus_case() -> void:
	var wall: Dictionary = LevelData.build_group({"group": "wall1", "zone": 1,
		"kind": "HIGH_WALL", "x": 6600.0, "w": 30.0})
	race.load_level([wall], [])
	_setup_at(6320.0)
	await _step_frames(20)
	var img := await _shot("octopus.png")
	# 触手是品红色系；统计屏幕下半（y 450..890）的紫/品红像素占比。
	var lo := 0
	var tot := 0
	for y in range(450, mini(890, img.get_height()), 4):
		for x in range(200, mini(1400, img.get_width()), 4):
			var c := img.get_pixel(x, y)
			tot += 1
			if c.r > c.g + 0.06 and c.b > c.g + 0.04 and c.a > 0.5:
				lo += 1
	var frac := float(lo) / float(maxi(tot, 1))
	print("OCTOPUS_LOWER_PURPLE %.3f" % frac)
	if frac < 0.06:
		failures.append("octopus_lower_purple=%.3f" % frac)
	# 跳跃窗口（x 两侧 ±40，y 130..260）必须基本干净：触手不能整块挡住。
	var busy := 0
	var win := 0
	for y in range(130, 260, 3):
		for x in range(6540, 6660, 3):
			var c2 := img.get_pixel(x - int(race.camera.position.x - 800.0), y)
			win += 1
			if c2.r > c2.g + 0.06 and c2.b > c2.g + 0.04:
				busy += 1
	print("OCTOPUS_WINDOW_PURPLE %.3f" % (float(busy) / float(maxi(win, 1))))


func _shadow_case() -> void:
	_setup_at(700.0)
	await _step_frames(10)
	var rb := {}
	var tu := {}
	for row in race.shadow_log:
		if String(row.get("who", "")) == "rabbit":
			rb = row
		elif String(row.get("who", "")) == "turtle":
			tu = row
	var dx := absf(float(rb.get("x", -9999.0)) - race.rabbit.position.x)
	print("SHADOW rabbit_kind=%s dx=%.1f turtle_kind=%s" % [
		String(rb.get("kind", "")), dx, String(tu.get("kind", ""))])
	if String(rb.get("kind", "")) != "shell" or dx > 12.0:
		failures.append("rabbit_shadow_%s_dx=%.1f" % [String(rb.get("kind", "")), dx])
	if String(tu.get("kind", "")) != "ripple":
		failures.append("turtle_shadow_kind=%s" % String(tu.get("kind", "")))
	# 深潜：乌龟不应再有水面椭圆，只保留涟漪。
	race.turtle.position.y = 470.0
	await _step_frames(4)
	for row2 in race.shadow_log:
		if String(row2.get("who", "")) == "turtle" \
				and String(row2.get("kind", "")) == "water":
			failures.append("turtle_deep_water_ellipse")


func _highlight_case() -> void:
	GameManager.current_control = "rabbit"
	race._last_control = "turtle"
	race._process(0.016)
	var mat_r: ShaderMaterial = race.cutout_rig._outline_mat.get("rabbit")
	var mat_t: ShaderMaterial = race.cutout_rig._outline_mat.get("turtle")
	var ar := float(mat_r.get_shader_parameter("outline_alpha"))
	var at := float(mat_t.get_shader_parameter("outline_alpha"))
	print("HIGHLIGHT rabbit=%.2f turtle=%.2f" % [ar, at])
	if ar < 0.4 or at > 0.01:
		failures.append("highlight_rabbit=%.2f_turtle=%.2f" % [ar, at])
	# 负向：切到乌龟后，只有乌龟描边。
	GameManager.current_control = "turtle"
	race._last_control = "rabbit"
	race._process(0.016)
	ar = float(mat_r.get_shader_parameter("outline_alpha"))
	at = float(mat_t.get_shader_parameter("outline_alpha"))
	print("HIGHLIGHT2 rabbit=%.2f turtle=%.2f" % [ar, at])
	if at < 0.4 or ar > 0.01:
		failures.append("highlight2_rabbit=%.2f_turtle=%.2f" % [ar, at])


func _idle_case() -> void:
	_setup_at(700.0)
	var lo := 999.0
	var hi := -999.0
	for i in 120:
		race._physics_process(1.0 / FPS)
		race.queue_redraw()
		await get_tree().process_frame
		var bone: Bone2D = race.cutout_rig.bones["r_leg_l"]
		var base: float = race.cutout_rig.base_rot["r_leg_l"]
		var deg := rad_to_deg(bone.rotation - base)
		lo = minf(lo, deg)
		hi = maxf(hi, deg)
	print("IDLE_LEG_RANGE deg=[%.2f,%.2f]" % [lo, hi])
	if absf(hi - lo) > 6.0:
		failures.append("idle_leg_range=%.2f" % (hi - lo))
	# 手臂保持姿势，不随速度摆动。
	var arm_deg := rad_to_deg(race.cutout_rig.bones["r_up_l"].rotation
		- race.cutout_rig.base_rot["r_up_l"])
	print("IDLE_ARM_DEG %.2f" % arm_deg)
	if absf(arm_deg) > 3.0:
		failures.append("idle_arm_deg=%.2f" % arm_deg)


func _region_diff(a: Image, b: Image, r: Rect2i) -> float:
	var total := 0.0
	var n := 0
	for y in range(r.position.y, mini(r.end.y, mini(a.get_height(), b.get_height())), 6):
		for x in range(r.position.x, mini(r.end.x, mini(a.get_width(), b.get_width())), 6):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			total += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)
			n += 1
	return total / float(maxi(n, 1)) * 255.0


func _region_avg(img: Image, r: Rect2i) -> Color:
	var acc := Vector3.ZERO
	var n := 0
	for y in range(r.position.y, mini(r.end.y, img.get_height()), 6):
		for x in range(r.position.x, mini(r.end.x, img.get_width()), 6):
			var c := img.get_pixel(x, y)
			acc += Vector3(c.r, c.g, c.b)
			n += 1
	return Color(acc.x / maxf(n, 1), acc.y / maxf(n, 1), acc.z / maxf(n, 1), 1.0)
