extends Node
## 渲染拆件角色的初始姿势（第一帧参考），透明底。
## 运行：Godot --path . --resolution 1600x900 res://scenes/render_character_pose.tscn

func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(2048, 2048)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var rig = preload("res://scenes/cutout_rig.tscn").instantiate()
	rig.race = null
	rig.show_turtle = true
	rig.show_rabbit = true
	rig.set_process(false)  # 关掉 idle 摆尾/歪头，保留 JSON 初始姿势
	rig.scale = Vector2(6.5, 6.5)
	# 姿势台壳心 (330,470)，skeleton 内部 0.40；4x 后放到 2048 中心。
	rig.position = Vector2(1024 - 103, 1024 + 306) - Vector2(330, 470) * 0.40 * 6.5
	vp.add_child(rig)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png("res://screenshots/ai_art_completion/character_initial_pose.png")
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path("res://art_source/character_ref"))
	img.save_png("res://art_source/character_ref/character_initial_pose.png")
	print("CAPTURE character_initial_pose ", img.get_size())
	get_tree().quit(0)
