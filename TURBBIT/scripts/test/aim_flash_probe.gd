extends Node
## 瞄准圈取证：把鲨群老大按在 WARN 末段，截一张看“最后一下重闪”。
## 用法（要窗口）：Godot_v4.7-stable_win64_console.exe --path TURBBIT res://scenes/aim_flash_probe.tscn

const RACE := preload("res://scenes/race.tscn")

var race


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	race._init_shark_pack()
	race.turtle.reset(Vector2(5000.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	await get_tree().physics_frame
	var a: Dictionary = race._pack_actor("leader")
	a["phase"] = "WARN"
	a["warn"] = 1.0
	a["t"] = 0.97
	a["target"] = "turtle"
	# 用 p = 0.97 落在一轮重闪的峰值附近。
	for i in 4:
		await get_tree().process_frame
	var dir := ProjectSettings.globalize_path("res://screenshots/_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	RenderingServer.force_draw()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join("aim_flash.png"))
	print("AIMFLASH saved ", dir.path_join("aim_flash.png"))
	get_tree().quit(0)
