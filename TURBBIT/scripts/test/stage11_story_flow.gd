extends Node
## FEEL-11 F：新流程接入测试。
## 首次开始 → 7 格连环画；看完/跳过后 → 教学；教学完成/跳过 → 正式比赛。
## 直接重开（result/retry）不再重复故事/教学。

var is_runner := false
var checks: Array = []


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
	GameManager.story_seen = false
	GameManager.intro_played = false
	GameManager.tutorial_done = false
	GameManager.story_flow_done = false
	GameManager.start_game_flow()
	for i in 4:
		await get_tree().process_frame
	_check("fresh_start_opens_comic", _scene("opening_comic.tscn"),
		str(get_tree().current_scene.scene_file_path) if get_tree().current_scene else "")
	var comic: Node = get_tree().current_scene
	comic._finish()
	# 2026-11-23：_finish 现在压黑 0.42 s + 魔法爆裂黑场 0.78 s，测试要等完整收尾。
	await get_tree().create_timer(1.4).timeout
	for i in 4:
		await get_tree().process_frame
	_check("comic_finish_opens_intro", _scene("intro.tscn"),
		str(get_tree().current_scene.scene_file_path) if get_tree().current_scene else "")
	var intro: Node = get_tree().current_scene
	intro._finish()
	for i in 4:
		await get_tree().process_frame
	_check("intro_finish_opens_tutorial", _scene("tutorial.tscn"),
		str(get_tree().current_scene.scene_file_path) if get_tree().current_scene else "")
	var tut: Node = get_tree().current_scene
	tut._finish()
	# 教学结束会先让大表哥/龟壳说完，再切正式比赛（1.4 s 过渡）。
	await get_tree().create_timer(1.6).timeout
	for i in 4:
		await get_tree().process_frame
	# 教学场景本身就是比赛容器：结束后收起教学 UI、恢复正赛参数，不换场景。
	_check("tutorial_finish_resumes_race", GameManager.tutorial_done
		and GameManager.story_flow_done
		and GameManager.state == GameManager.GameState.RUNNING
		and tut._overlay == null,
		"tutorial_done=%s flow_done=%s state=%s overlay=%s" % [
			str(GameManager.tutorial_done), str(GameManager.story_flow_done),
			GameManager.state_name(), str(tut._overlay)])
	GameManager.start_race()
	for i in 4:
		await get_tree().process_frame
	_check("retry_skips_story", _scene("race.tscn") and GameManager.story_seen
		and GameManager.tutorial_done,
		"%s story=%s tutorial=%s" % [str(get_tree().current_scene.scene_file_path),
			str(GameManager.story_seen), str(GameManager.tutorial_done)])
	_write()
	_finish()


func _write() -> void:
	var f := FileAccess.open("res://docs/reports/longrun/core-feel-11-flow.json",
		FileAccess.WRITE)
	f.store_string(JSON.stringify({"task": "TBB-CORE-FEEL-11 F",
		"generated_at": Time.get_datetime_string_from_system(),
		"checks": checks}, "  "))
	f.close()


func _scene(name: String) -> bool:
	var s := get_tree().current_scene
	return s != null and s.scene_file_path.ends_with(name)


func _check(n: String, ok: bool, d: String) -> void:
	checks.append({"name": n, "ok": ok, "detail": d})
	print(("ok    " if ok else "FAIL  ") + n + "  " + d)


func _finish() -> void:
	var failed := 0
	for c in checks:
		if not bool(c["ok"]):
			failed += 1
	print("FEEL-11 FLOW: %d/%d pass" % [checks.size() - failed, checks.size()])
	print("FEEL-11 FLOW RESULT: ", "PASS" if failed == 0 else "FAIL")
	get_tree().quit(0 if failed == 0 else 1)
