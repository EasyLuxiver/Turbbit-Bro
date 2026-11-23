extends Node
## 抓游戏里实际用的河豚/章鱼动画帧，供合成 GIF。
## 用法：godot --resolution 1280x720 res://tools/asset_gifs.tscn

var is_runner := false
const PDIR := "res://screenshots/gif_puffer"
const ODIR := "res://screenshots/gif_octopus"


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
	var pd := ProjectSettings.globalize_path(PDIR)
	var od := ProjectSettings.globalize_path(ODIR)
	DirAccess.make_dir_recursive_absolute(pd)
	DirAccess.make_dir_recursive_absolute(od)

	# 河豚：按 lead 取 7 个阶段（含最大帧的保持）。
	var leads := [590.0, 570.0, 558.0, 545.0, 530.0, 510.0, 500.0]
	for i in leads.size():
		var lead: float = leads[i]
		race.turtle.reset(Vector2(3295.0 - lead, race.surface_ref()))
		race.turtle.base_speed = 0.0
		race.turtle.speed = 0.0
		race.rabbit.reset()
		race.rabbit.attach(race.turtle.get_mount_point())
		race.mount.reset()
		race.mount.mark_riding()
		race._update_zone()
		race._update_camera()
		for f in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(
			pd.path_join("puffer_%02d.png" % i))
	print("PUFFER FRAMES ", leads.size())

	# 章鱼：固定机位，按游戏帧时长抓。
	race.turtle.reset(Vector2(6300.0, race.surface_ref()))
	race.turtle.base_speed = 0.0
	race.turtle.speed = 0.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._update_zone()
	race._update_camera()
	for f in 8:
		await get_tree().process_frame
	for i in 24:
		await get_tree().create_timer(0.09).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(
			od.path_join("octo_%02d.png" % i))
	print("OCTOPUS FRAMES 24")
	get_tree().quit(0)
