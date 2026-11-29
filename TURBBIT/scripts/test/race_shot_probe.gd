extends Node
## 定格取图探针（2026-11-26）：给像素分析用，不给人看。
## 把乌龟依次挪到 SHOT_XS 里给的几个 x，各停一会，存一张全屏 PNG。
## 用法（必须带窗口，headless 不渲染）：
##   Godot_v4.7-stable_win64_console.exe --path TURBBIT res://scenes/race_shot_probe.tscn
## 输出：screenshots/_probe/x<位置>.png

const Tuning = preload("res://scripts/systems/tuning.gd")
const RACE := preload("res://scenes/race.tscn")
const XS := [2000.0, 16000.0]

var race


func _ready() -> void:
	var dir := ProjectSettings.globalize_path("res://screenshots/_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	# 强制单只鲨鱼走一遍各相位，确认冲刺帧的绘制不炸。
	for ph in ["TELEGRAPH", "LUNGE", "RETREAT"]:
		race._ambush["shark1"] = {"phase": ph, "t": 0.2}
		race.turtle.position = Vector2(4820.0, Tuning.NEUTRAL_DEPTH)
		race.rabbit.position = race.turtle.get_mount_point()
		await _frames(8)
	print("SHARK phases drawn")
	# 河豚群判定诊断：把乌龟放在 gang1 的 x 上，看判定框和壳身框
	race.turtle.position = Vector2(16400.0, Tuning.NEUTRAL_DEPTH)
	race.rabbit.position = race.turtle.get_mount_point()
	await _frames(6)
	for gg in race.hazard_groups:
		if String(gg.get("group", "")) == "gang1":
			print("GANGDBG rect=", race.hazard_rect_live(gg, 0),
				" turtle_body=", race.turtle.get_body_rect(),
				" sink=", race._gang_sink.has("gang1"))
	# 强制撞晕，看转圈眼有没有画出来
	race.turtle.position = Vector2(2000.0, Tuning.NEUTRAL_DEPTH)
	race.rabbit.position = race.turtle.get_mount_point()
	await _frames(10)
	race.turtle_hit_fx_t = 0.9
	await _frames(6)
	var head: Vector2 = race.cutout_rig.bones["t_head"].global_position
	var on_screen: Vector2 = race.get_global_transform_with_canvas() * head
	print("HITFX head=", head, " screen=", on_screen)
	RenderingServer.force_draw()
	await RenderingServer.frame_post_draw
	var img2 := get_viewport().get_texture().get_image()
	img2.save_png(dir.path_join("hitfx.png"))
	for x in XS:
		race.turtle.position = Vector2(float(x), Tuning.NEUTRAL_DEPTH)
		race.rabbit.position = race.turtle.get_mount_point()
		await _frames(30)
		RenderingServer.force_draw()
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := dir.path_join("z3_%d.png" % int(x))
		img.save_png(path)
		print("SHOT ", path)
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
