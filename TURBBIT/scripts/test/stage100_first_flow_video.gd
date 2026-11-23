extends Node
## 首次流程录屏驱动：漫画 → 黑场 → 分镜 → 教学；用于 --write-movie。
var is_runner := false


func _ready() -> void:
	if not is_runner:
		var r := Node.new()
		r.set_script(get_script())
		r.set("is_runner", true)
		get_tree().root.add_child.call_deferred(r)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	GameManager.story_seen = false
	GameManager.intro_played = false
	GameManager.tutorial_done = false
	GameManager.story_flow_done = false
	GameManager.start_game_flow()
	# 漫画 3×7s + 过渡/黑场，给足 26s。
	await _scene_frames("opening_comic.tscn", 1560)
	# 分镜自动播完；若 12s 后还没换场，手动收尾。
	await _scene_frames("intro.tscn", 720)
	var s := get_tree().current_scene
	if s != null and String(s.scene_file_path).ends_with("intro.tscn") and s.has_method("_finish"):
		s._finish()
		await _frames(30)
	# 教学停留一拍，再结束；录到正式比赛开场。
	await _scene_frames("tutorial.tscn", 180)
	s = get_tree().current_scene
	if s != null and String(s.scene_file_path).ends_with("tutorial.tscn") and s.has_method("_finish"):
		s._finish()
	await _frames(120)
	print("FIRST FLOW VIDEO DONE scene=",
		String(get_tree().current_scene.scene_file_path) if get_tree().current_scene else "?")
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _scene_frames(name: String, n: int) -> void:
	for i in n:
		var s := get_tree().current_scene
		if s != null and String(s.scene_file_path).ends_with(name):
			await get_tree().process_frame
		else:
			await get_tree().process_frame
