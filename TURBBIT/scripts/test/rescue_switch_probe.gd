extends Node
## 临时诊断：兔子在水里时，切到兔子按 SPACE 会不会被自动拉上壳。
## A 乌龟在远处掠过；B 乌龟贴着兔子；C 对照组（乌龟受控 + SPACE 应接住）。

const RaceScene = preload("res://scenes/race.tscn")
const Tuning = preload("res://scripts/systems/tuning.gd")

var is_runner := false
var race: Node = null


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
	race = RaceScene.instantiate()
	add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	GameManager._reset_run()
	GameManager.state = GameManager.GameState.RUNNING
	race.setup_rescue_proto()
	await get_tree().physics_frame

	var a := await _case("A_far_control_rabbit", false, true, 650.0)
	var b := await _case("B_touch_control_rabbit", false, true, 0.0)
	var c := await _case("C_touch_control_turtle", false, false, 0.0)
	print("RESULT A=", JSON.stringify(a))
	print("RESULT B=", JSON.stringify(b))
	print("RESULT C=", JSON.stringify(c))
	get_tree().quit(0 if a["stayed_in_water"] and b["stayed_in_water"] and c["caught"] else 1)


func _case(label: String, air: bool, as_rabbit: bool, turtle_dx: float) -> Dictionary:
	race.start_rescue_proto(air)
	# 等兔子真正入水。
	for i in 240:
		if race.mount.state == "RESCUE_ACTIVE":
			break
		await get_tree().physics_frame
	if race.mount.state != "RESCUE_ACTIVE":
		return {"label": label, "error": "never entered water: " + str(race.mount.state)}
	var start: Vector2 = race.rabbit.position
	race.turtle.force_speed(0.0)
	race.turtle.position = Vector2(start.x + turtle_dx, start.y)
	GameManager.current_control = "rabbit" if as_rabbit else "turtle"
	Input.action_press("pop")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("pop")
	var max_move := 0.0
	var states: Array = []
	var caught_anytime := false
	for i in 150:
		await get_tree().physics_frame
		max_move = maxf(max_move, race.rabbit.position.distance_to(start))
		var st: String = str(race.mount.state)
		if st in ["CARRYING", "RIDING"] or race.rabbit.state == "RIDING":
			caught_anytime = true
		if states.is_empty() or states[-1] != st:
			states.append(st)
	var attached: bool = race.mount.state == "RIDING" or race.rabbit.state == "RIDING"
	var caught: bool = race.rescue_last_result == "caught" or attached
	return {
		"label": label,
		"control": GameManager.current_control,
		"turtle_dx": turtle_dx,
		"max_rabbit_move": snappedf(max_move, 0.1),
		"states": states,
		"attached": attached,
		"caught": caught or caught_anytime,
		"result": race.rescue_last_result,
		"reason": race.rescue_last_reason,
		"stayed_in_water": not attached and race.mount.state == "RESCUE_ACTIVE",
	}
