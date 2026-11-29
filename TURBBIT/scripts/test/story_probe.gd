extends Node
## 剧本节拍取证：鲨鱼露面 / 区域名 / 魔法师过场 各拍一张。
## 用法（要窗口）：Godot_v4.7-stable_win64_console.exe --path TURBBIT res://scenes/story_probe.tscn

const RACE := preload("res://scenes/race.tscn")

var race


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	var dir := ProjectSettings.globalize_path("res://screenshots/_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	# 1) Z1 鲨鱼露面（触发点 5900）。
	race.turtle.reset(Vector2(6980.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	for i in 60:
		await get_tree().physics_frame
	await _shot(dir, "story_cameo.png")
	# 2) Z2 区域名（换区触发）。
	race.turtle.reset(Vector2(10150.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	for i in 12:
		await get_tree().physics_frame
	await _shot(dir, "story_zone.png")
	# 3) 魔法师过场（触发点 33100）。
	race.turtle.reset(Vector2(33120.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	for i in 50:
		await get_tree().physics_frame
	await _shot(dir, "story_wizard.png")
	print("STORYPROBE done")
	get_tree().quit(0)


func _shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(name))
	print("STORYPROBE SHOT ", name)
