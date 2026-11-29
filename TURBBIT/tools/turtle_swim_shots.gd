extends Node
## 透明底抓乌龟游泳帧：直接驱动 rig 的鳍骨（不重排部件，避免拼错）。
## 用法：godot --path . res://tools/turtle_swim_shots.tscn

var is_runner := false
const OUT := "res://screenshots/turtle_swim_frames"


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
	var vp := SubViewport.new()
	vp.size = Vector2i(1400, 1200)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var rig = preload("res://scenes/cutout_rig.tscn").instantiate()
	rig.show_turtle = true
	rig.show_rabbit = false
	rig.position = Vector2(700.0, 500.0)
	rig.scale = Vector2(2.4, 2.4)
	vp.add_child(rig)
	await get_tree().process_frame
	await get_tree().process_frame
	rig.set_process(false)
	var dir := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(dir)
	var frames := 30
	var front: Bone2D = rig.bones.get("t_front_fin")
	var rear: Bone2D = rig.bones.get("t_rear_fin")
	var head: Bone2D = rig.bones.get("t_head")
	for i in frames:
		var t := float(i) / 25.0
		var w := 2.0 * PI / 1.2
		var paddle := sin(w * 3.0 * t)
		if front != null:
			front.rotation = rig.base_rot["t_front_fin"] + deg_to_rad(12.0 * paddle)
		if rear != null:
			rear.rotation = rig.base_rot["t_rear_fin"] \
				+ deg_to_rad(7.0 * sin(w * 3.0 * t + PI))
		if head != null:
			head.rotation = rig.base_rot["t_head"] \
				+ deg_to_rad(2.2 * sin(w * t + 0.5))
		rig.position.y = 500.0 + 3.0 * sin(w * t) * 2.4
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(
			dir.path_join("tswim_%02d.png" % i))
	# 给合成脚本：前鳍在画面里的矩形（画辅助线的位置）
	var spr = rig.sprites.get("t_front_fin")
	if spr != null:
		var r: Rect2 = spr.get_global_rect()
		var f := FileAccess.open("res://screenshots/turtle_swim_fin.json", FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({
				"x": r.position.x, "y": r.position.y,
				"w": r.size.x, "h": r.size.y}))
			f.close()
	print("TURTLE FRAMES ", frames)
	get_tree().quit(0)
