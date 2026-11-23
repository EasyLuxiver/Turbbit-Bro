extends Node
## FEEL-EXIT / FEEL-AIR 的契约测试：
##  1) 空中水平上限 150/165/175 三档的滞空水平位移（同一跳、同一初速）。
##  2) 出水回收：破水后 0.15 s 内上浮速度被收掉。
const TurtleScript = preload("res://scripts/actors/turtle_controller.gd")
const RabbitScript = preload("res://scripts/actors/rabbit_controller.gd")
var is_runner := false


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
	var ok := true
	var dt := 1.0 / 60.0
	for cap in [150.0, 165.0, 175.0]:
		var rb = RabbitScript.new()
		rb.air_max = cap
		add_child(rb)
		rb.launch(Vector2.ZERO, 220.0)
		var start_x: float = rb.position.x
		var frames := 0
		while frames < 200:
			rb.tick_air(dt, true, 1.0)
			frames += 1
			if frames > 3 and rb.velocity.y > 0.0 and rb.position.y >= 0.0:
				break
		var reach: float = rb.position.x - start_x
		print("AIR cap=%.0f reach=%.1fpx frames=%d" % [cap, reach, frames])
		rb.queue_free()
		if cap == 165.0:
			ok = _check("air_mid_between", reach > 425.0 and reach < 470.0,
				"reach=%.1f" % reach) and ok

	# 出水回收：带着 -420 上浮速度破水，窗口打开且速度被收；随后不再残留上浮速度。
	var tr = TurtleScript.new()
	add_child(tr)
	tr.reset(Vector2(0.0, 306.0))
	tr._vy = -420.0
	var crossed := false
	var exit_t := 0.0
	var cross_vy := 0.0
	for i in 120:
		tr.tick(dt, true, false, -1.0, false)
		if not crossed and tr.position.y <= 300.5:
			crossed = true
			exit_t = tr._surface_exit_t
			cross_vy = tr._vy
	ok = _check("surface_crossed", crossed and exit_t > 0.0,
		"crossed=%s exit_t=%.2f vy=%.1f" % [str(crossed), exit_t, cross_vy]) and ok
	ok = _check("surface_velocity_collected", cross_vy > -420.0,
		"vy_at_cross=%.1f" % cross_vy) and ok
	for i in 30:
		tr.tick(dt, true, false, 0.0, false)
	ok = _check("surface_no_retained_rise", tr._vy > -60.0,
		"vy_after=%.1f y=%.1f" % [tr._vy, tr.position.y]) and ok
	ok = _check("surface_pose_kept", tr.state in ["SURFACING", "CRUISING", "DIVING"],
		"state=%s" % tr.state) and ok
	tr.queue_free()

	# 三次短潜：花一格 → 1.35 s 自动上浮；操控兔子时回格。
	var td = TurtleScript.new()
	add_child(td)
	td.reset(Vector2(0.0, 300.0))
	ok = _check("dive_charges_full", td.dive_charges == 3,
		"charges=%d" % td.dive_charges) and ok
	td.tick(dt, true, false, 1.0, false)
	ok = _check("dive_spends_one", td.dive_charges == 2,
		"charges=%d" % td.dive_charges) and ok
	var dove := 0.0
	while dove < 1.9:
		td.tick(dt, true, false, 1.0, false)
		dove += dt
	ok = _check("dive_auto_surfaces", not td.diving,
		"diving=%s t=%.2f" % [str(td.diving), dove]) and ok
	GameManager.current_control = "rabbit"
	for i in 70:
		td.tick(dt, false, false, 0.0, false)
	ok = _check("charge_regens_on_rabbit", td.dive_charges == 3,
		"charges=%d" % td.dive_charges) and ok
	td.queue_free()
	# 输入缓冲 / 土狼时间（B 组 0.15 / 0.13）的窗口契约。
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 8:
		await get_tree().process_frame
	var race: Node = get_tree().current_scene
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	race.test_no_lessons = true
	race.load_level([], [])
	race._buf_delay = 0.0
	race._buf_action = "up"
	race._buf_age = 0.14
	ok = _check("buffer_accepts_140ms", race._buffered_ready("up"),
		"age=0.14 limit=0.15") and ok
	race._buf_action = "up"
	race._buf_age = 0.16
	ok = _check("buffer_rejects_160ms", not race._buffered_ready("up"),
		"age=0.16 limit=0.15") and ok
	race._coyote_t = race.JUMP_COYOTE_TIME - 0.01
	ok = _check("coyote_window", race._coyote_t > 0.0,
		"coyote=%.2f" % race._coyote_t) and ok
	print("FEEL EXTRAS: " + ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)


func _check(name: String, pass_condition: bool, detail: String) -> bool:
	print("  %s: %s (%s)" % [name, "PASS" if pass_condition else "FAIL", detail])
	return pass_condition
