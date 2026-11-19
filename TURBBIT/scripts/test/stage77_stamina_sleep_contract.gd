extends Node
## 2026-11-19 新契约：体力三档消耗、力竭停住 + SPACE 出发、乌龟走神条更短。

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
	race.test_disable_hazards = true
	race.load_level([], [])
	_test_drain_tiers()
	_test_dive_scaling()
	_test_debt_repay_and_clear()
	_test_sleep_growth()
	print("STAGE77 CONTRACT: " + ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _fresh(stamina: float) -> void:
	race.turtle.reset(Vector2(1000.0, race.surface_ref()))
	race.turtle.stamina = stamina
	race.turtle.stamina_exhausted_t = 0.0
	race.turtle.stamina_requires_release = false
	race.turtle.stamina_recovering = false
	race.turtle.diving = false


func _dive_for(seconds: float) -> float:
	var before: float = race.turtle.stamina
	var n := int(seconds * FPS)
	for i in n:
		race.turtle.tick(1.0 / FPS, true, false, 1.0, false, 220.0)
	return (before - race.turtle.stamina) / maxf(seconds, 0.001)


## 满格 16/s、两格 26/s、一格 40/s（允许浮点误差）。
func _test_drain_tiers() -> void:
	_fresh(100.0)
	var full := _dive_for(1.0)
	_fresh(70.0)
	var mid := _dive_for(1.0)
	_fresh(39.0)
	var low := _dive_for(0.5)
	_fresh(19.0)
	var critical := _dive_for(0.5)
	_check("drain_full_slow", absf(full - 10.0) < 1.0, "full=%.1f/s" % full)
	_check("drain_mid", absf(mid - 16.0) < 1.0, "mid=%.1f/s" % mid)
	_check("drain_low_fast", absf(low - 24.0) < 1.0, "low=%.1f/s" % low)
	_check("drain_critical_fastest", absf(critical - 32.0) < 1.0,
		"critical=%.1f/s" % critical)
	_check("drain_monotonic", full < mid and mid < low and low < critical,
		"%.0f < %.0f < %.0f < %.0f" % [full, mid, low, critical])


## 新规则：力竭不停住；体力只影响下潜速度和深度。
func _test_dive_scaling() -> void:
	# 满体力潜 2 秒
	_fresh(100.0)
	var full_y := 0.0
	for i in 120:
		race.turtle.tick(1.0 / FPS, true, false, 1.0, false, 220.0)
	full_y = race.turtle.position.y
	# 低体力潜 2 秒：更浅
	_fresh(5.0)
	for i in 120:
		race.turtle.tick(1.0 / FPS, true, false, 1.0, false, 220.0)
	var low_y: float = race.turtle.position.y
	_check("low_stamina_dives_shallower", low_y < full_y - 10.0,
		"full_y=%.1f low_y=%.1f" % [full_y, low_y])
	# 透支：体力空了仍能潜，但开始欠债
	_fresh(2.0)
	for i in 30:
		race.turtle.tick(1.0 / FPS, true, false, 1.0, false, 220.0)
	_check("overdraft_continues", race.turtle.diving and race.turtle.stamina_debt > 0.0,
		"diving=%s debt=%.1f" % [str(race.turtle.diving), race.turtle.stamina_debt])
	# 松开后正常恢复
	for i in 60:
		race.turtle.tick(1.0 / FPS, true, false, 0.0, false, 220.0)
	_check("release_recovers", race.turtle.stamina > 4.0,
		"stamina=%.1f in 1s" % race.turtle.stamina)
	# 体力越低回得越慢：空条 1 秒的回量应小于半条时的回量。
	var low_gain: float = race.turtle.stamina
	race.turtle.stamina = 50.0
	for i in 60:
		race.turtle.tick(1.0 / FPS, true, false, 0.0, false, 220.0)
	var mid_gain: float = race.turtle.stamina - 50.0
	_check("recover_slower_when_low", low_gain < mid_gain,
		"low_gain=%.1f mid_gain=%.1f" % [low_gain, mid_gain])


## 欠债：浮在水面慢慢还，吃海藻一次清掉。
func _test_debt_repay_and_clear() -> void:
	_fresh(2.0)
	for i in 30:
		race.turtle.tick(1.0 / FPS, true, false, 1.0, false, 220.0)
	var debt0: float = race.turtle.stamina_debt
	# 透支期间由兔子氧气承担压力。
	GameManager.oxygen = 7.0
	race._update_oxygen(1.0)
	_check("overdraft_drains_oxygen", GameManager.oxygen < 7.0,
		"oxygen=%.2f" % GameManager.oxygen)
	# 先回满当前上限，再浮在水面还债
	race.turtle.stamina = 100.0 - debt0
	race.turtle.position.y = 304.0
	for i in 60:
		race.turtle.tick(1.0 / FPS, true, false, 0.0, false, 220.0)
	var debt1: float = race.turtle.stamina_debt
	_check("debt_repays_at_surface", debt0 > 0.0 and debt1 < debt0,
		"debt %.1f -> %.1f" % [debt0, debt1])
	race.turtle.refill_stamina()
	_check("seaweed_clears_debt", is_equal_approx(race.turtle.stamina_debt, 0.0)
		and is_equal_approx(race.turtle.stamina, 100.0),
		"debt=%.1f stamina=%.1f" % [race.turtle.stamina_debt,
			race.turtle.stamina])


## 乌龟走神条 10 s 满## 乌龟走神条 10 s 满，兔子 16 s 满（只算“没被操控”的那个）。
func _test_sleep_growth() -> void:
	race.test_no_mischief = false
	race._sleep = {"rabbit": 0.0, "turtle": 0.0}
	race._sleep_event_role = ""
	race._sleep_phase = ""
	race._sleep_cd = 0.0
	GameManager.current_control = "rabbit"
	GameManager.accident_state = "NONE"
	race.showtime_active = false
	race._tick_sleep(1.0)
	var turtle_growth: float = float(race._sleep["turtle"])
	race._sleep = {"rabbit": 0.0, "turtle": 0.0}
	GameManager.current_control = "turtle"
	race._tick_sleep(1.0)
	var rabbit_growth: float = float(race._sleep["rabbit"])
	_check("turtle_sleep_shorter", absf(turtle_growth - 10.0) < 0.5,
		"turtle=%.1f/s (10s full)" % turtle_growth)
	_check("rabbit_sleep_longer", absf(rabbit_growth - 6.25) < 0.5,
		"rabbit=%.1f/s (16s full)" % rabbit_growth)


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("  ok   " + name + "  " + detail)
	else:
		failures.append(name)
		print("  FAIL " + name + "  " + detail)
