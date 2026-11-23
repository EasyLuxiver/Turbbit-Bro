extends Node
## 可读性验收：靠近/远离障碍、下潜极限、冲浪尾迹，四张固定机位截图。

const LevelData = preload("res://scripts/systems/level_data.gd")
const OUT := "res://docs/reports/readability"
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
	var gate := LevelData.build_group({"group": "read_gate", "zone": 1,
		"kind": "DIVE_GATE", "x": 1500.0, "w": 180.0})
	race.load_level([gate], [])
	race._hud_layer.visible = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))

	_set_actor(1100.0, 300.0, 0.0, false)
	await _frames(6)
	await _save("near-gate.png")
	_set_actor(800.0, 300.0, 0.0, false)
	await _frames(6)
	await _save("far-gate.png")

	_set_actor(1100.0, 470.0, 0.0, true)
	await _frames(6)
	await _save("dive-deep.png")
	_set_actor(1100.0, 300.0, 0.0, false)
	await _frames(6)
	await _save("dive-clean.png")

	_set_actor(1100.0, 300.0, 260.0, false)
	await _frames(10)
	await _save("surf-wake.png")

	# 提亮 A/B：同一机位、同一静止姿势，只切 cutout_rig.modulate。
	_set_actor(1100.0, 300.0, 0.0, false)
	var bright_on: Color = race.cutout_rig.modulate
	race.cutout_rig.modulate = Color.WHITE
	await _frames(4)
	await _save("bright-off.png")
	race.cutout_rig.modulate = bright_on
	await _frames(4)
	await _save("bright-on.png")

	# 吊网取消：Z2 的 LOW_BIRD 默认身份必须是海鸥，不是货网。
	var bird := LevelData.build_group({"group": "read_bird", "zone": 2,
		"kind": "LOW_BIRD", "x": 1500.0, "w": 150.0})
	race.load_level([bird], [])
	_set_actor(1100.0, 300.0, 0.0, false)
	await _frames(12)
	await _save("seagull-z2.png")

	var buoy := LevelData.build_group({"group": "read_buoy", "zone": 1,
		"kind": "SURFACE_ROCK", "x": 1500.0, "w": 120.0, "identity": "buoy"})
	race.load_level([buoy], [])
	_set_actor(1100.0, 300.0, 0.0, false)
	await _frames(10)
	await _save("buoy.png")

	# Z2 的默认 SURFACE_ROCK 不能再画成木浮台/小车。
	var z2rock := LevelData.build_group({"group": "read_z2_rock", "zone": 2,
		"kind": "SURFACE_ROCK", "x": 16500.0, "w": 130.0})
	race.load_level([z2rock], [])
	_set_actor(16000.0, 300.0, 0.0, false)
	race._update_zone()
	race._update_camera()
	await _frames(8)
	await _save("z2-surface-rock.png")

	var puffer := LevelData.build_group({"group": "read_puffer", "zone": 1,
		"kind": "SURFACE_ROCK", "x": 1500.0, "w": 120.0, "identity": "sea_rock"})
	race.load_level([puffer], [])
	_set_actor(1100.0, 300.0, 0.0, false)
	await _frames(8)
	await _save("puffer.png")
	print("READABILITY CAPTURE: PASS identity=%s z2=%s" % [
		String(bird.get("identity", "")), String(z2rock.get("identity", ""))])
	get_tree().quit(0)


func _set_actor(x: float, y: float, speed: float, diving: bool) -> void:
	race.turtle.reset(Vector2(x, y))
	race.turtle.base_speed = 220.0
	race.turtle.speed = speed
	race.turtle.diving = diving
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._update_camera()
	race.queue_redraw()


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var p := ProjectSettings.globalize_path(OUT).path_join(name)
	get_viewport().get_texture().get_image().save_png(p)
	print("CAPTURE ", p)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
