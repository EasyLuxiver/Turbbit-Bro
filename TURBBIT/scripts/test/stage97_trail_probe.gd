extends Node
## 尾迹取证：水面 / 下潜 / 出水三张同机位截图；不改玩法。
const LevelData = preload("res://scripts/systems/level_data.gd")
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
	for i in 8:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	race.test_no_lessons = true
	race.load_level([], [])
	race.turtle.reset(Vector2(1200.0, race.surface_ref()))
	race.turtle.base_speed = 220.0
	race.turtle.speed = 220.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._update_camera()
	# 水面历史：每 0.04s 前进 8.8 px
	for i in 18:
		race.turtle.position.x += 8.8
		if race.cutout_rig != null:
			race.cutout_rig.sync_positions(race.turtle.position, race.rabbit.position)
		race._tick_trail(0.04)
	print("TRAIL DEBUG speed=%.1f turtle=%s pts=%s" % [
		race.turtle.speed, str(race.turtle.position), str(race._trail_pts)])
	await _shot("trail-surface.png")
	# 下潜历史：沉到 484，继续向前
	race.turtle.diving = true
	race.turtle.position.y = 484.0
	for i in 18:
		race.turtle.position.x += 8.8
		race._tick_trail(0.04)
	await _shot("trail-dive.png")
	# 出水：回水面，下一次 tick 触发水滴，0.2s 后水面尾迹恢复
	race.turtle.diving = false
	race.turtle.position.y = race.surface_ref()
	for i in 8:
		race.turtle.position.x += 8.8
		race._tick_trail(0.04)
	await _shot("trail-exit.png")
	print("TRAIL PROBE: PASS points=%d" % race._trail_pts.size())
	get_tree().quit(0)


func _shot(name: String) -> void:
	race._update_camera()
	race.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://docs/reports/readability")
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png(dir.path_join(name))
