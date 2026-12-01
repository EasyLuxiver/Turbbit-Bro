extends Node
## HUD 台词框取证：触发一句台词，截底部区域。
## 用法（要窗口）：Godot_v4.7-stable_win64_console.exe --path TURBBIT res://scenes/hud_say_probe.tscn

const RACE := preload("res://scenes/race.tscn")

var race


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	race.turtle.reset(Vector2(3000.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	await get_tree().physics_frame
	GameManager.bro_say.emit("rabbit", "别硬顶！先换人！")
	for i in 10:
		await get_tree().process_frame
	var dir := ProjectSettings.globalize_path("res://screenshots/_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	RenderingServer.force_draw()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join("hud_say.png"))
	print("HUDSAY saved")
	# 2026-11-29：再截一条普通反馈（撞了一下），确认底部台词统一样式。
	# 先把对白收掉，否则反馈会被“对白优先”规则压住。
	GameManager.bro_say.emit("", "")
	for i in 4:
		await get_tree().process_frame
	GameManager.feedback.emit("被掀翻了！", "hit")
	for i in 6:
		await get_tree().process_frame
	RenderingServer.force_draw()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		dir.path_join("hud_feedback.png"))
	print("HUDSAY feedback saved")
	get_tree().quit(0)
