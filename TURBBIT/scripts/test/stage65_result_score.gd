extends Node
## PHASE3：结算明细逐项对账。使用固定事件，不跑完整比赛。

var is_runner := false
var failures: Array[String] = []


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
	Locale.set_language("zh")
	GameManager.test_no_best = true
	GameManager.grade = "B"
	GameManager.finish_time = 123.45
	GameManager.accident_count = 2
	GameManager.clean_pass_count = 4
	GameManager.score_log.clear()
	for i in 2:
		GameManager.score_log.append({"reason": "clean", "points": 100})
	GameManager.score_log.append({"reason": "precise:LOW_BEAM", "points": 150})
	GameManager.score_log.append({"reason": "bro_dive", "points": 250})
	GameManager.score_log.append({"reason": "mistake:RABBIT_SLIP", "points": -100})
	GameManager.score_log.append({"reason": "joint", "points": -200})
	GameManager.total_score = 300
	var scene: Node = load("res://scenes/result.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 3:
		await get_tree().process_frame
	var joined := "\n".join(_label_texts(scene))
	_check("result_total", joined.contains("300") and joined.contains("本局得分"),
		joined)
	for token in ["普通通过", "精准动作", "BRO DIVE", "失误", "联合事故", "总计"]:
		_check("result_row_" + token, joined.contains(token), token)
	_check("result_no_duplicate_clean",
		joined.count("普通通过") == 1 and joined.count("OBSTACLES CLEARED") == 0,
		joined)
	print("STAGE65 RESULT SCORE: "
		+ ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _label_texts(n: Node) -> Array[String]:
	var out: Array[String] = []
	if n is Label:
		out.append((n as Label).text)
	for c in n.get_children():
		out.append_array(_label_texts(c))
	return out


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("  ok   " + name + "  " + detail)
	else:
		failures.append(name)
		print("  FAIL " + name + "  " + detail)
