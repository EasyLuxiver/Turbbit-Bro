extends Node
var is_runner := false

func _ready() -> void:
	if not is_runner:
		var r := Node.new(); r.set_script(get_script()); r.set("is_runner", true)
		get_tree().root.add_child.call_deferred(r); return
	await get_tree().process_frame
	for who in ["rabbit", "turtle"]:
		var vp := SubViewport.new(); vp.size = Vector2i(2048, 2048)
		vp.transparent_bg = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var rig = preload("res://scenes/cutout_rig.tscn").instantiate()
		rig.race = null; rig.show_turtle = who == "turtle"; rig.show_rabbit = who == "rabbit"
		rig.set_process(false); rig.scale = Vector2(6.5, 6.5)
		rig.position = Vector2(1024 - 103, 1024 + 306) - Vector2(330, 470) * 0.40 * 6.5
		vp.add_child(rig)
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		var dir := ProjectSettings.globalize_path("res://art_source/character_ref")
		DirAccess.make_dir_recursive_absolute(dir)
		img.save_png(dir.path_join("char_%s_6x5.png" % who))
		var bb := img.get_used_rect()
		print("CHAR REF %s bbox=%s game_size=%.1fx%.1f" % [who,str(bb),
			float(bb.size.x)/6.5,float(bb.size.y)/6.5])
		vp.queue_free()
		await get_tree().process_frame
	get_tree().quit(0)
