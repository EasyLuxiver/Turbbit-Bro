extends Node
## PHASE2：gate7 长礁拱的力竭与氧气专项。

const LevelData = preload("res://scripts/systems/level_data.gd")
const FPS := 60.0

var is_runner := false
var race: Node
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
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 5:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = false
	var gate: Dictionary = {}
	for g in LevelData.groups():
		if String(g.get("group", "")) == "gate7":
			gate = g
	_check("gate7_found", not gate.is_empty(), str(gate))
	if gate.is_empty():
		_finish()
		return
	race.load_level([gate], [])
	var rect: Rect2 = gate["rects"][0]
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.current_control = "turtle"
	GameManager.oxygen = 7.0
	GameManager.accident_state = "NONE"
	race.hazard_cooldown = 0.0
	race.turtle.reset(Vector2(rect.position.x - 300.0, race.surface_ref()))
	race.turtle.speed = 260.0
	race.turtle.base_speed = 260.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	Input.action_press("down")
	var passed := false
	for i in 300:
		race._physics_process(1.0 / FPS)
		if race.turtle.position.x > rect.end.x + 70.0:
			passed = true
			break
	Input.action_release("down")
	_check("gate7_dive_pass", passed and GameManager.state != GameManager.GameState.FAILED,
		"x=%.1f stamina=%.1f ox=%.2f state=%s" % [
			race.turtle.position.x, race.turtle.stamina, GameManager.oxygen,
			GameManager.state_name()])
	_check("gate7_keeps_oxygen_for_rescue", GameManager.oxygen > 6.0,
		"oxygen=%.2f" % GameManager.oxygen)
	_check("gate7_costs_stamina", race.turtle.stamina < 140.0,
		"stamina=%.1f" % race.turtle.stamina)

	# 低力竭进入长礁拱：允许先在水面恢复，再重新下潜通过，不能形成必死。
	race.turtle.reset(Vector2(rect.position.x - 300.0, race.surface_ref()))
	race.turtle.speed = 260.0
	race.turtle.base_speed = 260.0
	race.turtle.stamina = 10.0
	race.turtle.stamina_exhausted_t = 0.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	GameManager.oxygen = 7.0
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	# 先试一段，力竭后松开 ↓，让乌龟在水里慢速恢复，再重新下潜。
	Input.action_press("down")
	for i in 45:
		race._physics_process(1.0 / FPS)
	Input.action_release("down")
	for i in 240:
		race._physics_process(1.0 / FPS)
	# 新规则：力竭停住后要按一下 SPACE 才重新出发。
	Input.action_press("pop")
	race._physics_process(1.0 / FPS)
	Input.action_release("pop")
	Input.action_press("down")
	var recovered_pass := false
	for i in 420:
		race._physics_process(1.0 / FPS)
		if race.turtle.position.x > rect.end.x + 70.0:
			recovered_pass = true
			break
	Input.action_release("down")
	_check("gate7_low_stamina_recovers", recovered_pass,
		"x=%.1f stamina=%.1f ox=%.2f state=%s" % [
			race.turtle.position.x, race.turtle.stamina, GameManager.oxygen,
			GameManager.state_name()])

	# 新规则：体力只影响下潜速度和深度，力竭不停、不禁潜。
	race.turtle.reset(Vector2(1000.0, race.surface_ref()))
	race.turtle.stamina = 180.0
	for i in 120:
		race.turtle.tick(1.0 / FPS, true, false, 1.0, false, 220.0)
	var full_y: float = race.turtle.position.y
	race.turtle.reset(Vector2(1000.0, race.surface_ref()))
	race.turtle.stamina = 5.0
	for i in 120:
		race.turtle.tick(1.0 / FPS, true, false, 1.0, false, 220.0)
	_check("stamina_scales_dive", race.turtle.position.y < full_y - 10.0,
		"full_y=%.1f low_y=%.1f" % [full_y, race.turtle.position.y])
	_check("overdraft_after_empty", race.turtle.stamina_debt > 0.0,
		"diving=%s debt=%.1f" % [str(race.turtle.diving),
			race.turtle.stamina_debt])
	for i in 60:
		race.turtle.tick(1.0 / FPS, true, false, 0.0, false, 220.0)
	_check("release_recovers_stamina", race.turtle.stamina > 4.0,
		"stamina=%.1f" % race.turtle.stamina)

	# 壳顶住时，按住 ↓ 也应能恢复，而不是和实体推出每帧互推。
	race.turtle.reset(Vector2(1000.0, race.surface_ref()))
	race.turtle.stamina = 0.0
	race.turtle.stamina_recovering = true
	race.turtle.stamina_requires_release = false
	race.turtle.shell_blocked = true
	race.turtle.tick(1.0 / FPS, true, false, 1.0, false, 220.0)
	_check("shell_blocked_recovers", race.turtle.stamina > 0.05
		and not race.turtle.diving,
		"stamina=%.1f diving=%s" % [race.turtle.stamina,
			str(race.turtle.diving)])

	# 氧气只在救援/落水时消耗。
	race.turtle.reset(Vector2(1200.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.position = race.turtle.get_mount_point() + Vector2(0, 120)
	race.mount.reset()
	race.mount.mark_rescue_active(3.2)
	GameManager.waterlogged = 0
	GameManager.oxygen = 7.0
	race._update_oxygen(0.5)
	var rescue_o2: float = GameManager.oxygen
	var rescue_bubbles: bool = race.oxygen_bubbles_visible()
	race.mount.mark_riding()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.rabbit.position = race.turtle.get_mount_point() + Vector2(0, 120)
	GameManager.oxygen = 7.0
	race._update_oxygen(0.5)
	var ride_o2: float = GameManager.oxygen
	var ride_bubbles: bool = race.oxygen_bubbles_visible()
	# 气泡搬到 HUD 后，角色头顶只在低氧时出现。
	GameManager.oxygen = 2.0
	var low_bubbles: bool = race.oxygen_bubbles_visible()
	_check("oxygen_rescue_only", rescue_o2 < GameManager.oxygen_capacity()
		and is_equal_approx(ride_o2, GameManager.oxygen_capacity())
		and not rescue_bubbles and not ride_bubbles and low_bubbles,
		"rescue=%.2f ride=%.2f bubbles rescue=%s ride=%s low=%s" % [
			rescue_o2, ride_o2, str(rescue_bubbles), str(ride_bubbles),
			str(low_bubbles)])
	_finish()


func _finish() -> void:
	var ok := checks.all(func(c): return bool(c["ok"]))
	print("STAGE68 STAMINA/OXYGEN: " + ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)


func _check(name: String, ok: bool, detail: String) -> void:
	checks.append({"name": name, "ok": ok})
	print(("ok   " if ok else "FAIL ") + name + "  " + detail)
