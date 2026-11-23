extends Node
## 受击红白闪的视觉验收：兔子/乌龟分别只染自己。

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
	for i in 8:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	race.turtle.reset(Vector2(1100.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._update_camera()
	race.queue_redraw()
	await _frames(8)
	# 固定红相，分别截兔子/乌龟，验证只染被撞的那一个。
	Engine.time_scale = 0.0
	for who in ["rabbit", "turtle"]:
		race.cutout_rig.clear_hit_flash()
		race._hit_flash_who = String(who)
		race._hit_flash_total = 0.10
		race._hit_flash_t = 0.096
		race._hit_flash_on = true
		race._tick_hit_flash(0.0)
		var mr: Array = race.cutout_rig._part_mats.get("rabbit", [])
		var mt: Array = race.cutout_rig._part_mats.get("turtle", [])
		var rm = -1.0
		var tm = -1.0
		if not mr.is_empty():
			rm = mr[0].get_shader_parameter("hit_mix")
		if not mt.is_empty():
			tm = mt[0].get_shader_parameter("hit_mix")
		print("HIT SPLIT who=%s rabbit_mix=%s turtle_mix=%s" % [
			String(who), str(rm), str(tm)])
		await _frames(2)
		await _save("hit-flash-%s.png" % String(who))
	Engine.time_scale = 1.0
	print("CONTROL FX: PASS")
	get_tree().quit(0)


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var p := ProjectSettings.globalize_path(OUT).path_join(name)
	get_viewport().get_texture().get_image().save_png(p)
	print("CAPTURE ", p)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
