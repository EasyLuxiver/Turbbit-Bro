extends Node
## 复现：切到兔子后立刻起跳，水平速度是否丢失。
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
	race.test_disable_hazards = true
	race.test_no_lessons = true
	await get_tree().create_timer(0.8).timeout
	var t: Node = race.turtle
	var r: Node = race.rabbit
	print("PROBE before control=%s turtle_speed=%.1f rabbit_state=%s mount=%s" % [
		GameManager.current_control, float(t.speed), String(r.state),
		String(race.mount.state)])
	# 场景 B：乌龟先跃起，立刻切到兔子再按上（BRO OLLIE）
	Input.action_press("up")
	await get_tree().create_timer(0.05).timeout
	Input.action_release("up")
	print("PROBE leap=%s" % String(t.leap_active))
	GameManager.set_control("rabbit")
	await get_tree().process_frame
	Input.action_press("up")
	await get_tree().create_timer(0.08).timeout
	Input.action_release("up")
	print("PROBE after jump vy=(%.1f,%.1f) state=%s turtle_speed=%.1f" % [
		r.velocity.x, r.velocity.y, String(r.state), float(t.speed)])
	var x0: float = r.position.x
	await get_tree().create_timer(0.55).timeout
	print("PROBE drift dx=%.1f rabbit_state=%s turtle_dx=%.1f" % [
		float(r.position.x) - x0, String(r.state),
		float(t.position.x) - x0])
	print("PROBE JUMP: " + ("PASS" if float(r.position.x) - x0 > 50.0 else "FAIL"))
	get_tree().quit(0)
