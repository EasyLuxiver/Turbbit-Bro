extends Node
## 2026-11-22 polish contract:
## 1) tutorial -> race resets time/score/accidents (tutorial does not count);
## 2) R on the fail page retries;
## 3) the five tight pairs are widened.

const LevelData = preload("res://scripts/systems/level_data.gd")
const FPS := 60.0

var is_runner := false
var failures: Array[String] = []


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
	await _tutorial_handoff()
	await _fail_retry()
	_spacing()
	print("POLISH CONTRACT: " + ("PASS" if failures.is_empty() else "FAIL")
		+ " " + str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)


func _tutorial_handoff() -> void:
	GameManager.test_no_best = true
	var tut = load("res://scenes/tutorial.tscn").instantiate()
	get_tree().root.add_child(tut)
	for i in 8:
		await get_tree().process_frame
	GameManager.race_time = 42.0
	GameManager.accident_count = 3
	GameManager.total_score = 900
	GameManager.score_log.append({"reason": "clean", "points": 100})
	GameManager.clean_pass_count = 5
	GameManager.perfect_streak = 4
	GameManager.set_oxygen(3.0)
	tut.race.turtle.stamina = 12.0
	var x_before: float = 6900.0
	tut.race.turtle.position.x = x_before
	tut._finish()
	tut._process(1.5)
	_check("tutorial_time_reset", GameManager.race_time < 0.1,
		"t=%.2f" % GameManager.race_time)
	_check("tutorial_accidents_reset", GameManager.accident_count == 0,
		"acc=%d" % GameManager.accident_count)
	_check("tutorial_score_reset", GameManager.total_score == 0
		and GameManager.score_log.is_empty(), "score=%d log=%d" % [
			GameManager.total_score, GameManager.score_log.size()])
	_check("tutorial_pass_reset", GameManager.clean_pass_count == 0)
	_check("tutorial_oxygen_refilled", GameManager.oxygen >= 6.9,
		"ox=%.1f" % GameManager.oxygen)
	_check("tutorial_stamina_refilled", tut.race.turtle.stamina > 99.0,
		"st=%.1f" % tut.race.turtle.stamina)
	_check("tutorial_position_kept", absf(tut.race.turtle.position.x - x_before) < 1.0,
		"x=%.1f" % tut.race.turtle.position.x)
	_check("tutorial_handoff_no_best_false", not GameManager.test_no_best)
	tut.queue_free()
	await get_tree().process_frame


func _fail_retry() -> void:
	GameManager.state = GameManager.GameState.FAILED
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_R
	ev.pressed = true
	GameManager._unhandled_input(ev)
	for i in 6:
		await get_tree().process_frame
	var scene := get_tree().current_scene
	_check("fail_R_retries", scene != null and String(scene.scene_file_path).ends_with("race.tscn"),
		"scene=" + (String(scene.scene_file_path) if scene != null else "null"))


func _spacing() -> void:
	var by := {}
	for g in LevelData.groups():
		by[String(g["group"])] = g
	var pairs := [
		["rock3", "birdC", 1.5],
		["birdC", "wall1", 1.7],
		["wall3", "beam7", 2.1],
		["shark9", "bird8", 2.3],
		["bird9", "rock12", 2.0],
	]
	for p in pairs:
		var a: Dictionary = by.get(p[0], {})
		var b: Dictionary = by.get(p[1], {})
		if a.is_empty() or b.is_empty():
			failures.append("missing_group_%s_%s" % [p[0], p[1]])
			continue
		var zone: int = int(a.get("zone", 1))
		var speed := 220.0 if zone == 1 else (240.0 if zone == 2 else 260.0)
		var gap := float(b["rects"][0].position.x) - (
			float(a["rects"][0].position.x) + float(a["rects"][0].size.x))
		var sec := gap / speed
		print("SPACING %s->%s gap=%.0f %.2fs" % [p[0], p[1], gap, sec])
		if sec < float(p[2]):
			failures.append("spacing_%s_%s_%.2f" % [p[0], p[1], sec])


func _check(name: String, ok: bool, detail: String = "") -> void:
	print("%s %s %s" % ["ok  " if ok else "FAIL", name, detail])
	if not ok:
		failures.append(name)
