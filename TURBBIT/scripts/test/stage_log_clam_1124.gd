extends Node
## 11.24 新浮木 / 新河蚌接入检查：纹理路径、尺寸比例、闸门绘制尺寸。
const RaceScript = preload("res://scripts/race.gd")
const LOG_PATH := "res://art_source/scene/floating_log/log_1124_cut.png"
const CLAM_PATH := "res://art_source/scene/generated/clam_1124b.png"
var is_runner := false
var race: Node


func _ready() -> void:
	if not is_runner:
		var runner := Node.new()
		runner.set_script(get_script())
		runner.set("is_runner", true)
		get_tree().root.add_child.call_deferred(runner)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await _run()


func _run() -> void:
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 8:
		await get_tree().process_frame
	race = get_tree().current_scene
	var ok := true

	var logs: Array = race.get("_art_log_texs")
	ok = _check("log_count", logs.size() == 1, str(logs.size())) and ok
	if logs.size() == 1:
		var log_tex := logs[0] as Texture2D
		var lp := log_tex.resource_path if log_tex != null else "<null>"
		ok = _check("log_path", lp == LOG_PATH, lp) and ok
		if log_tex != null:
			var aspect := float(log_tex.get_width()) / float(log_tex.get_height())
			ok = _check("log_aspect", absf(aspect - 150.0 / 602.0) < 0.001,
				"%.4f" % aspect) and ok

	var clam := race.get("_art_clam_tex") as Texture2D
	var cp := clam.resource_path if clam != null else "<null>"
	ok = _check("clam_path", cp == CLAM_PATH, cp) and ok
	if clam != null:
		ok = _check("clam_size", clam.get_width() == 616 and clam.get_height() == 426,
			"%dx%d" % [clam.get_width(), clam.get_height()]) and ok
		var h := 152.0
		var w := h * float(clam.get_width()) / float(clam.get_height())
		ok = _check("clam_draw_w", absf(w - 219.8) < 0.5, "%.1f" % w) and ok

	print("LOG CLAM 1124: " + ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)


func _check(name: String, pass_condition: bool, detail: String) -> bool:
	print("  %s: %s (%s)" % [name, "PASS" if pass_condition else "FAIL", detail])
	return pass_condition
