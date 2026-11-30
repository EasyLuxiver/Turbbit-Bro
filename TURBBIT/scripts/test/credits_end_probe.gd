extends Node
## 名单末尾取证：打开制作人员名单，把滚动推进到 96%，截图看“本次冒险”块。
const MENU := preload("res://scenes/menu.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")

func _ready() -> void:
	await get_tree().process_frame
	var menu = MENU.instantiate()
	get_tree().root.add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.hit_obstacle = 5
	GameManager.hit_water = 2
	GameManager.hit_oxygen = 0
	GameManager.best_score = 5120
	menu._on_credits()
	for i in 8:
		await get_tree().process_frame
	menu._credits_t = 31.0
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := ProjectSettings.globalize_path("res://screenshots/_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join("credits_end.png"))
	print("CREDITSEND max=", LevelDataScript.max_score())
	get_tree().quit(0)
