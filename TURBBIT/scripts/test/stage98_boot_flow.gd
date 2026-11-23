extends Node
## 后续启动：story_flow_done 时不应再播漫画，直接进主菜单。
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
	GameManager.story_seen = true
	GameManager.intro_played = true
	GameManager.tutorial_done = true
	GameManager.story_flow_done = true
	get_tree().change_scene_to_file("res://scenes/opening_comic.tscn")
	for i in 12:
		await get_tree().process_frame
	var s := get_tree().current_scene
	var path := String(s.scene_file_path) if s != null else ""
	var ok := path.ends_with("menu.tscn")
	print("BOOT FLOW path=%s result=%s" % [path, "PASS" if ok else "FAIL"])
	get_tree().quit(0 if ok else 1)
