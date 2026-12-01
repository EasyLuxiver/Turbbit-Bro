extends Node
## 开场动画取图：在镜头左移的过程中截一张，检查最右边有没有露边。
const INTRO := preload("res://scenes/intro.tscn")
func _ready() -> void:
	await get_tree().process_frame
	var n = INTRO.instantiate()
	get_tree().root.add_child(n)
	for i in 150:
		await get_tree().process_frame
	var dir := ProjectSettings.globalize_path("res://screenshots/_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join("intro_pan.png"))
	print("INTROSHOT saved")
	get_tree().quit(0)
