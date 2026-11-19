extends Node
## PHASE2：影子模式对照。新旧两套判断逐帧比，游戏仍由旧路径驱动。
## 输出：docs/reports/longrun/collision-shadow.json

const OUT := "res://docs/reports/longrun/collision-shadow.json"
const FPS := 60.0

var is_runner := false
var race: Node
var diffs: Array = []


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
	for i in 5:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_no_finish = true
	race.collision_shadow = true
	race.collision_shadow_diffs.clear()
	# 40 s 脚本巡航：不追求打得好看，只求把每种障碍都碰一遍。
	for i in int(40.0 * FPS):
		var t := float(i) / FPS
		_sync_input(t)
		race._physics_process(1.0 / FPS)
		if GameManager.state != GameManager.GameState.RUNNING:
			break
	Input.action_release("down")
	Input.action_release("up")
	# 定点补课：每组障碍前重放“正确动作 / 错误动作”各一遍，覆盖巡航没碰到的类型。
	_targeted_pass()
	diffs = race.collision_shadow_diffs.duplicate()
	_write()
	var ok: bool = diffs.is_empty()
	print("COLLISION SHADOW: %s  diffs=%d frames=%d x=%.0f" % [
		"PASS" if ok else "FAIL", diffs.size(), int(40.0 * FPS),
		race.turtle.position.x])
	if not ok:
		for d in diffs.slice(0, 8):
			print("  diff ", d)
	get_tree().quit(0 if ok else 1)


## 每组障碍前各试两种动作：不作为 / 正确动作，制造命中、顶住、滑过三类接触。
func _targeted_pass() -> void:
	var groups: Array = race.hazard_groups.duplicate()
	for g in groups:
		var kind := String(g.get("kind", ""))
		if not (kind in ["SURFACE_ROCK", "DIVE_GATE", "HIGH_WALL", "FLOATING_LOG",
				"LOW_BEAM", "SHARK"]):
			continue
		for mode in ["idle", "answer"]:
			GameManager.state = GameManager.GameState.RUNNING
			GameManager.accident_state = "NONE"
			race.turtle.reset(Vector2(LevelData_start(g) - 260.0, race.surface_ref()))
			race.turtle.speed = 220.0
			race.turtle.base_speed = 220.0
			race.turtle.stamina = 180.0
			race.turtle.stamina_exhausted_t = 0.0
			race.rabbit.reset()
			race.rabbit.attach(race.turtle.get_mount_point())
			GameManager.current_control = "turtle"
			race._bonk_streak = 0
			race._bounce_cd = 0.0
			race._bonk_lock_t = 0.0
			race._bonk_anim_active = false
			Input.action_release("down")
			Input.action_release("up")
			for i in 150:
				_apply_answer(kind, mode, float(i) / FPS)
				race._physics_process(1.0 / FPS)
				if GameManager.state != GameManager.GameState.RUNNING:
					GameManager.state = GameManager.GameState.RUNNING
					GameManager.accident_state = "NONE"
	Input.action_release("down")
	Input.action_release("up")


func _apply_answer(kind: String, mode: String, t: float) -> void:
	if mode == "idle":
		return
	match kind:
		"SURFACE_ROCK", "LOW_BEAM":
			if t > 0.25 and t < 0.35:
				Input.action_press("up")
			else:
				Input.action_release("up")
		"DIVE_GATE", "FLOATING_LOG":
			if t < 1.2:
				Input.action_press("down")
			else:
				Input.action_release("down")
		_:
			pass


func LevelData_start(group: Dictionary) -> float:
	var rect: Rect2 = group["rects"][0]
	return rect.position.x


## 固定节拍的下潜/跃起，让实心障碍、浮木、闸门、高墙都产生接触。
func _sync_input(t: float) -> void:
	var cycle := fmod(t, 3.0)
	if cycle < 0.9:
		Input.action_release("down")
		Input.action_release("up")
	elif cycle < 1.8:
		Input.action_press("down")
		Input.action_release("up")
	else:
		Input.action_release("down")
		if cycle > 2.3 and cycle < 2.45:
			Input.action_press("up")
		else:
			Input.action_release("up")


func _write() -> void:
	var dir := ProjectSettings.globalize_path("res://docs/reports/longrun")
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(ProjectSettings.globalize_path(OUT), FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"frames": int(40.0 * FPS),
		"diffs": diffs,
		"diff_count": diffs.size(),
	}, "  "))
	f.close()
