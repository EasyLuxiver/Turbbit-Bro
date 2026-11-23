extends Node
## LIGHT-PILOT：只给角色拆件加轻微法线光，输出同机位 A/B 两张图。
## 背景/水面/障碍完全不动，用来判断“平涂 → 有体积”的幅度是否合适。

const LevelData = preload("res://scripts/systems/level_data.gd")
const OUT := "res://docs/reports/lighting"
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
	for i in 6:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	var buoy := LevelData.build_group({"group": "pilot_buoy", "zone": 1,
		"kind": "SURFACE_ROCK", "x": 1200.0, "w": 120.0, "identity": "buoy"})
	race.load_level([buoy], [])
	race.turtle.reset(Vector2(1110.0, race.surface_ref() + 4.0))
	race.turtle.base_speed = 0.0
	race.turtle.speed = 0.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._update_camera()
	race.camera.position = Vector2(1180.0, 292.0)
	race.camera.zoom = Vector2(2.2, 2.2)
	race.cutout_rig.set_light_pilot_enabled(true)
	race.queue_redraw()
	await _frames(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	race.cutout_rig.set_normal_light(0.0)
	race.queue_redraw()
	await _frames(3)
	await _save("pilot-flat.png")
	race._apply_zone_light()
	race.queue_redraw()
	await _frames(3)
	await _save("pilot-normal-zone.png")
	race.cutout_rig.set_normal_light(0.65)
	race.queue_redraw()
	await _frames(3)
	await _save("pilot-normal-065.png")
	# 每区固定光向：Z2 顶棚漫射、Z3 右上落日。截一张确认不会变塑料。
	for pair in [[15000.0, "z2"], [35000.0, "z3"]]:
		race.turtle.reset(Vector2(float(pair[0]), race.surface_ref()))
		race.rabbit.reset()
		race.rabbit.attach(race.turtle.get_mount_point())
		race.mount.reset()
		race.mount.mark_riding()
		race._update_zone()
		race._update_camera()
		race.queue_redraw()
		await _frames(6)
		await _save("pilot-normal-%s.png" % String(pair[1]))
	print("LIGHT PILOT: PASS zone maps=%d" % race.cutout_rig._normal_cache.size())
	get_tree().quit(0)


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var p := ProjectSettings.globalize_path(OUT).path_join(name)
	get_viewport().get_texture().get_image().save_png(p)
	print("CAPTURE ", p)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
