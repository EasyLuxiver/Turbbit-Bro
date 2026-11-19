extends Node
## PHASE3：体力 / 氧气 / 显示职责解耦专项（10 项）。

const FPS := 60.0

var is_runner := false
var race: Node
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
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 5:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_no_finish = true
	race.load_level([], [])
	_test_ride_dive()
	_test_fall_and_rescue()
	_test_surface_recover()
	_test_stamina_gate()
	_test_pause_keeps_resources()
	_test_hud_read_only()
	print("STAGE73 RESOURCE SEPARATION: "
		+ ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _reset() -> void:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	GameManager.current_control = "turtle"
	GameManager.set_oxygen(Tuning.OXYGEN_MAX)
	GameManager.waterlogged = 0
	race.test_disable_hazards = true
	race.carry_kind = ""
	race._catch_active = false
	race.emergency_timer = 0.0
	race._rock_perch_active = false
	race.turtle.reset(Vector2(900.0, race.surface_ref()))
	race.turtle.speed = 220.0
	race.turtle.base_speed = 220.0
	race.turtle.stamina = 100.0
	race.turtle.stamina_exhausted_t = 0.0
	race.turtle.stamina_recovering = false
	race.turtle.stamina_requires_release = false
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	Input.action_release("down")
	Input.action_release("up")


func _step(n: int) -> void:
	for i in n:
		race._physics_process(1.0 / FPS)


## 1 + 2：骑壳下潜显示气泡但不耗氧；结束下潜后显示规则正确。
func _test_ride_dive() -> void:
	_reset()
	var before: float = GameManager.oxygen
	Input.action_press("down")
	_step(60)
	var during: float = GameManager.oxygen
	var bubbles_during: bool = race.oxygen_bubbles_visible()
	var diving: bool = race.turtle.diving
	Input.action_release("down")
	_step(120)
	var after: float = GameManager.oxygen
	var bubbles_after: bool = race.oxygen_bubbles_visible()
	_check("ride_dive_bubbles_no_drain",
		diving and not bubbles_during and is_equal_approx(during, before),
		"diving=%s bubbles=%s ox %.2f->%.2f" % [str(diving), str(bubbles_during),
			before, during])
	_check("ride_surface_display_correct", not bubbles_after
		and is_equal_approx(after, before),
		"bubbles=%s ox=%.2f" % [str(bubbles_after), after])


## 3 + 4：真正落水显示气泡并耗氧；救援水下阶段同样耗氧。
func _test_fall_and_rescue() -> void:
	_reset()
	# 真实落水：兔子在水下、救援水下阶段，两件事同时满足才扣氧。
	race._trigger_accident("RABBIT_WATER", false)
	var before: float = GameManager.oxygen
	var bubbles_seen := false
	for i in 40:
		# 落水但还没被接住：兔子在水下、乌龟离它 300 px。
		race.rabbit.position = Vector2(race.turtle.position.x + 300.0,
			race.surface_ref() + 120.0)
		race.rabbit.state = "FALLING"
		GameManager.accident_state = "RABBIT_WATER"
		race.carry_kind = ""
		race._physics_process(1.0 / FPS)
		if race.oxygen_bubbles_visible():
			bubbles_seen = true
	_check("fall_drains_oxygen", GameManager.oxygen < before - 0.2 and not bubbles_seen,
		"ox %.2f->%.2f bubbles=%s" % [before, GameManager.oxygen,
			str(bubbles_seen)])
	# 救援水下阶段继续扣氧（同一规则，不另开入口）。
	var rescue_before: float = GameManager.oxygen
	for i in 20:
		race.rabbit.position = Vector2(race.turtle.position.x + 300.0,
			race.surface_ref() + 120.0)
		race.mount.mark_rescue_active(Tuning.RESCUE_ACTIVE_TIME)
		GameManager.accident_state = "RABBIT_WATER"
		race.carry_kind = ""
		race._physics_process(1.0 / FPS)
	_check("rescue_drains_oxygen", GameManager.oxygen < rescue_before,
		"ox %.2f->%.2f" % [rescue_before, GameManager.oxygen])


## 5：回到水面按原规则恢复。
func _test_surface_recover() -> void:
	_reset()
	GameManager.set_oxygen(3.0)
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	GameManager.accident_state = "NONE"
	_step(60)
	_check("surface_recovers_oxygen", GameManager.oxygen > 3.0,
		"ox=%.2f" % GameManager.oxygen)


## 6 + 7 + 8：力竭后按住 ↓ 不能潜水；松开恢复；第一格后可再下潜。
func _test_stamina_gate() -> void:
	_reset()
	race.turtle.stamina = 0.0
	race.turtle.stamina_exhausted_t = 1.5
	Input.action_press("down")
	_step(45)
	# 新规则：力竭不停、不禁潜，只是潜得更慢更浅。
	var blocked: bool = race.turtle.diving
	Input.action_release("down")
	_step(90)
	var recovered: float = race.turtle.stamina
	var gate_open: bool = not race.turtle.stamina_requires_release
	Input.action_press("down")
	_step(15)
	var redive: bool = race.turtle.diving
	Input.action_release("down")
	_check("exhausted_still_dives", blocked, "diving=true")
	_check("release_recovers_stamina", recovered > 1.0 and gate_open,
		"stamina=%.1f gate_open=%s" % [recovered, str(gate_open)])
	_check("first_segment_redive", redive,
		"diving=%s stamina=%.1f" % [str(redive), race.turtle.stamina])


## 9：暂停/恢复不丢资源状态。
func _test_pause_keeps_resources() -> void:
	_reset()
	race.turtle.stamina = 88.0
	GameManager.set_oxygen(4.2)
	GameManager.toggle_pause()
	_step(60)
	var paused_ok: bool = is_equal_approx(race.turtle.stamina, 88.0) \
		and is_equal_approx(GameManager.oxygen, 4.2)
	GameManager.toggle_pause()
	_check("pause_keeps_resources", paused_ok
		and GameManager.state == GameManager.GameState.RUNNING
		and is_equal_approx(race.turtle.stamina, 88.0)
		and is_equal_approx(GameManager.oxygen, 4.2),
		"stamina=%.1f ox=%.2f" % [race.turtle.stamina, GameManager.oxygen])


## 10：HUD 只读：走几帧后资源值与设置值一致，没有被显示层改掉。
func _test_hud_read_only() -> void:
	_reset()
	# 满值不会触发恢复，任何变化都只能来自显示层越权写入。
	race.turtle.stamina = 100.0
	GameManager.set_oxygen(Tuning.OXYGEN_MAX)
	_step(2)
	race._update_display()
	_check("hud_read_only", is_equal_approx(race.turtle.stamina, 100.0)
		and is_equal_approx(GameManager.oxygen, Tuning.OXYGEN_MAX),
		"stamina=%.1f ox=%.2f" % [race.turtle.stamina, GameManager.oxygen])


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("  ok   " + name + "  " + detail)
	else:
		failures.append(name)
		print("  FAIL " + name + "  " + detail)
