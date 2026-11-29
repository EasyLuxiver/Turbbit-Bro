extends Node
## HUD 失控爆开取证：直接触发一次紫色爆开并截图。
## 用法（要窗口）：Godot_v4.7-stable_win64_console.exe --path TURBBIT res://scenes/hud_burst_probe.tscn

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
	for i in 25:
		await get_tree().process_frame
	var hud = race.hud
	# 用真实路径把失控推到满值，让行按正常布局出现。
	hud.rabbit_drift_row.visible = true
	for i in 6:
		await get_tree().process_frame
	hud.rabbit_drift_bar.value = 100.0
	hud._drift_full_prev["rabbit"] = false
	print("HUD BURST bar_pos=", hud.rabbit_drift_bar.global_position,
		" size=", hud.rabbit_drift_bar.size, " layer=", hud._fx_layer)
	hud._check_drift_burst("rabbit", 100.0, hud.rabbit_drift_bar)
	print("HUD BURST pending=", hud._bursts.size())
	for i in 10:
		await get_tree().process_frame
	var dir := ProjectSettings.globalize_path("res://screenshots/_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		dir.path_join("hud_burst.png"))
	print("HUD BURST saved")
	get_tree().quit(0)
