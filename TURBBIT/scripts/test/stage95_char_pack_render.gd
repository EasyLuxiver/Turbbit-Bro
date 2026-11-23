extends Node
## 拆件打包用：把兔子/乌龟/两人组合按当前 pose.json 渲染成透明 PNG。
## 输出到 art_source/character_ref/，不进入正式游戏流程。
var is_runner := false


func _ready() -> void:
	if not is_runner:
		var r := Node.new()
		r.set_script(get_script())
		r.set("is_runner", true)
		get_tree().root.add_child.call_deferred(r)
		return
	await get_tree().process_frame
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(
		"res://art_source/character_ref"))
	for mode in ["rabbit", "turtle", "pair"]:
		var vp := SubViewport.new()
		vp.size = Vector2i(2048, 2048)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var rig = preload("res://scenes/cutout_rig.tscn").instantiate()
		rig.race = null
		rig.show_turtle = mode in ["turtle", "pair"]
		rig.show_rabbit = mode in ["rabbit", "pair"]
		rig.scale = Vector2(6.5, 6.5)
		rig.position = Vector2(1024 - 103, 1024 + 306) \
			- Vector2(330, 470) * 0.40 * 6.5
		vp.add_child(rig)
		for i in 8:
			await get_tree().process_frame
		rig.set_process(false)
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		var bb := img.get_used_rect()
		var pad := 12
		var crop := Rect2i(
			maxi(0, bb.position.x - pad),
			maxi(0, bb.position.y - pad),
			mini(img.get_width() - maxi(0, bb.position.x - pad),
				bb.size.x + pad * 2),
			mini(img.get_height() - maxi(0, bb.position.y - pad),
				bb.size.y + pad * 2))
		var out := img.get_region(crop)
		var path := ProjectSettings.globalize_path(
			"res://art_source/character_ref/char_%s_6x5_trim.png" % mode)
		out.save_png(path)
		print("CHAR PACK %s bbox=%s trim=%s game=%.1fx%.1f" % [
			mode, str(bb), str(crop),
			float(crop.size.x) / 6.5, float(crop.size.y) / 6.5])
		vp.queue_free()
		await get_tree().process_frame
	get_tree().quit(0)
