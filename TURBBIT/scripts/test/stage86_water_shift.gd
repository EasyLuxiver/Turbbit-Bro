extends Node
## 回归：兔子落水后反复 SHIFT，不能靠换人/计时器自动回壳。

const LevelData = preload("res://scripts/systems/level_data.gd")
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
	for i in 6:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	race.test_no_lessons = true
	race.test_no_mischief = true
	race.test_no_showtime = true
	race.turtle.reset(Vector2(1400.0, race.surface_ref()))
	race.turtle.base_speed = 220.0
	race.turtle.speed = 220.0
	race.rabbit.reset()
	race.rabbit.position = Vector2(1000.0, race.surface_ref() + 130.0)
	race.rabbit.state = "FALLING_WATER"
	GameManager.accident_state = "NONE"
	race._trigger_accident("RABBIT_WATER")
	await _frames(4)
	var fail := ""
	for i in 180:
		if i % 20 == 0:
			GameManager.shift_lock_t = 0.0
			GameManager.toggle_control()
		await get_tree().process_frame
		if String(race.rabbit.state) != "FALLING_WATER":
			fail = "rabbit_state=%s at frame %d" % [race.rabbit.state, i]
			break
		if String(race.mount.state) == "RIDING" or String(race.mount.state) == "RESCUING":
			fail = "mount_state=%s at frame %d" % [race.mount.state, i]
			break
		if GameManager.accident_state == "NONE":
			fail = "accident_cleared at frame %d" % i
			break
	print("WATER SHIFT: " + ("PASS" if fail == "" else "FAIL " + fail))
	get_tree().quit(0 if fail == "" else 1)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
