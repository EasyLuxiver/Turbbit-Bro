extends Node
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
	for i in 10:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.opening_active = false
	race.test_no_finish = true
	race.test_no_lessons = true
	race.test_disable_hazards = true
	var g: Dictionary = {}
	for it in race.hazard_groups:
		if String(it.get("group", "")) == "bird1":
			g = it
			break
	if g.is_empty():
		print("PROBE no bird1"); get_tree().quit(1); return
	var bx: float = float(g["rects"][0].position.x)
	race.rabbit.state = "CROUCHING"
	var worst := 999.0
	var worst_lead := 0.0
	for lead in range(700, -300, -10):
		race.turtle.position.x = bx + 60.0 - float(lead)
		await get_tree().process_frame
		var body: Rect2 = race.bird_drawn_rect(g)
		var rr: Rect2 = race.rabbit.get_body_rect()
		var dx := maxf(0.0, maxf(body.position.x - rr.end.x, rr.position.x - body.end.x))
		var dy := maxf(0.0, maxf(body.position.y - rr.end.y, rr.position.y - body.end.y))
		var d := sqrt(dx * dx + dy * dy)
		if d < worst:
			worst = d
			worst_lead = float(lead)
	print("PROBE crouch min gap %.1f at lead %.0f" % [worst, worst_lead])
	print("PROBE crouch: " + ("PASS" if worst > 2.0 else "FAIL"))
	get_tree().quit(0)
