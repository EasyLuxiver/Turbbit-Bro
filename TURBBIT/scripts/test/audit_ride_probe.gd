extends Node
## 只读审计探针（不修改任何游戏逻辑）：
## 1) 骑乘兔在通过实心障碍时，是否被推离壳的挂载点（视觉上“兔子被拽飞/掉队”）。
## 2) 壳在这些障碍前的速度是否被压到 0 并卡住。
## 运行：godot --headless --path . res://scenes/audit_ride_probe.tscn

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

	var wanted := ["rock2", "rock15", "rock11", "gate1", "gate4", "wall1", "log1", "log6"]
	for gname in wanted:
		var g := _group_by_name(gname)
		if g.is_empty():
			print("RIDE %s: no group" % gname)
			continue
		_pass_group(g, "answer")
		_pass_group(g, "idle")
	Input.action_release("down")
	Input.action_release("up")
	get_tree().quit(0)


func _group_by_name(gname: String) -> Dictionary:
	for g in race.hazard_groups:
		if String(g.get("group", "")) == gname:
			return g
	return {}


func _pass_group(g: Dictionary, mode: String) -> void:
	var kind := String(g.get("kind", ""))
	var r0: Rect2 = g["rects"][0]
	var start_x: float = r0.position.x - 240.0
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race.turtle.reset(Vector2(start_x, race.surface_ref()))
	race.turtle.speed = 220.0
	race.turtle.base_speed = 220.0
	race.turtle.stamina = 180.0
	race.turtle.stamina_exhausted_t = 0.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	GameManager.current_control = "turtle"
	Input.action_release("down")
	Input.action_release("up")

	var worst := 0.0
	var worst_f := -1
	var worst_state := ""
	var worst_x := 0.0
	var worst_dx := 0.0
	var worst_dy := 0.0
	var worst_raw := ""
	var overlap := 0
	var min_speed := 1.0e9
	var hits := 0
	for i in 220:
		_apply(kind, mode, float(i) / 60.0)
		race._physics_process(1.0 / 60.0)
		if GameManager.state != GameManager.GameState.RUNNING:
			GameManager.state = GameManager.GameState.RUNNING
			GameManager.accident_state = "NONE"
			hits += 1
		var mp: Vector2 = race.turtle.get_mount_point()
		var d: float = race.rabbit.position.distance_to(mp)
		min_speed = minf(min_speed, float(race.turtle.speed))
		if d > worst:
			worst = d
			worst_f = i
			worst_state = String(race.rabbit.state)
			worst_x = race.turtle.position.x
			worst_dx = race.rabbit.position.x - mp.x
			worst_dy = race.rabbit.position.y - mp.y
			worst_raw = "rabbit.pos=%s mount=%s body=%s" % [
				str(race.rabbit.position.round()), str(mp.round()),
				str(race.rabbit.get_body_rect())]
		if d > 8.0:
			overlap += 1
	print("RIDE %-13s %-6s worst=%6.1f px  frame=%3d  rabbit=%-9s turtle_x=%7.0f  d=(%+.0f,%+.0f)  offs>8px:%3d frames  min_speed=%6.1f  accidents=%d  group=%s"
		% [kind, mode, worst, worst_f, worst_state, worst_x, worst_dx, worst_dy, overlap, min_speed, hits, String(g.get("group", ""))])
	if worst_raw != "":
		print("      %s" % worst_raw)


func _apply(kind: String, mode: String, t: float) -> void:
	Input.action_release("down")
	Input.action_release("up")
	if mode == "idle":
		return
	match kind:
		"DIVE_GATE", "FLOATING_LOG":
			if t < 0.9:
				Input.action_press("down")
		"HIGH_WALL":
			if t > 0.30 and t < 0.42:
				Input.action_press("up")
		"SURFACE_ROCK":
			if t > 0.55 and t < 0.66:
				Input.action_press("up")
