extends Node
## 只读审计探针 2：wall1（第一面章鱼触手高墙）的翻越时机窗口扫描。
## 对每个起跳时刻跑一次定点通过，输出“能不能过 / 怎么失败的”。

const WALL_GROUP := "wall1"

var is_runner := false
var race: Node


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
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 5:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_no_finish = true
	var g := {}
	for h in race.hazard_groups:
		if String(h.get("group", "")) == WALL_GROUP:
			g = h
			break
	if g.is_empty():
		print("WALL: group not found")
		get_tree().quit(0)
		return
	var rect: Rect2 = g["rects"][0]
	print("WALL %s tip=%s body=%s" % [WALL_GROUP, str(g["rects"][0]), str(g["rects"][1])])
	var ok_count := 0
	var total := 0
	for step in 33:
		var t0 := 0.20 + float(step) * 0.04
		for extra in [0.0, 0.25, 0.45]:
			total += 1
			if _attempt(rect, t0, extra):
				ok_count += 1
	print("WALL WINDOW: ok=%d / %d" % [ok_count, total])
	get_tree().quit(0)


func _attempt(rect: Rect2, t0: float, extra: float) -> bool:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race.turtle.reset(Vector2(rect.position.x - 260.0, race.surface_ref()))
	race.turtle.speed = 220.0
	race.turtle.base_speed = 220.0
	race.turtle.stamina = 180.0
	race.turtle.stamina_exhausted_t = 0.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	GameManager.current_control = "turtle"
	Input.action_release("down")
	Input.action_release("up")
	var leap_f := int(t0 * 60.0)
	var jump_f := int((t0 + extra) * 60.0)
	var max_x := 0.0
	var accident := ""
	var rabbit_state := ""
	for i in 300:
		Input.action_release("up")
		if i == leap_f or i == jump_f:
			Input.action_press("up")
		race._physics_process(1.0 / 60.0)
		max_x = maxf(max_x, float(race.turtle.position.x))
		rabbit_state = String(race.rabbit.state)
		if GameManager.accident_state != "NONE" and accident == "":
			accident = String(GameManager.accident_state)
		if GameManager.state != GameManager.GameState.RUNNING:
			break
	var passed := max_x > rect.end.x + 120.0 and accident == ""
	print("  leap@%.2f jump+%.2f  max_x=%7.0f  %s  rabbit=%-9s  accident=%s"
		% [t0, extra, max_x, "PASS" if passed else "FAIL", rabbit_state,
			accident if accident != "" else "-"])
	return passed
