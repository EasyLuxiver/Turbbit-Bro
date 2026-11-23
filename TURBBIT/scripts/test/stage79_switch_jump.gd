extends Node
## REPRO: rabbit jumps over the HIGH_WALL (octopus) first, then SHIFT to turtle.
## Does turtle still leap on ↑? Logs every gate in the leap path.

const LevelData = preload("res://scripts/systems/level_data.gd")
const FPS := 60.0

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
	race.test_no_lessons = true
	race.test_no_mischief = true
	race.test_no_showtime = true
	var g: Dictionary = LevelData.build_group({"group": "wall1", "zone": 1,
		"kind": "HIGH_WALL", "x": 1200.0, "w": 30.0})
	race.load_level([g], [])
	race.world_end = 999999.0

	# 起点：乌龟朝墙，兔子已骑在壳上；先控兔子。
	race.turtle.reset(Vector2(900.0, race.surface_ref()))
	race.turtle.base_speed = 220.0
	race.turtle.speed = 220.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	GameManager.current_control = "rabbit"
	GameManager.accident_state = "NONE"
	GameManager.state = GameManager.GameState.RUNNING
	race._last_control = "rabbit"

	# 兔子先按 ↑ 起跳，越过触手（起飞点离墙约 300 px）。
	for i in 60:
		if i == 8:
			Input.action_press("up")
		if i == 12:
			Input.action_release("up")
		race._physics_process(1.0 / FPS)
		if i == 20:
			print("PRE-SHIFT rabbit.state=%s mount=%s turtle=(%.0f,%.0f) leap_count=%d" % [
				race.rabbit.state, race.mount.state, race.turtle.position.x,
				race.turtle.position.y, race.turtle.leap_count])

	# 切到乌龟，再按 ↑。
	GameManager.toggle_control()
	print("AFTER SHIFT control=%s accident=%s can_leap=%s cooldown=%.2f pending=%s" % [
		GameManager.current_control, GameManager.accident_state,
		race.turtle.can_leap(), race.turtle.leap_cooldown, str(race.turtle.leap_pending)])
	for i in 30:
		if i == 6:
			Input.action_press("up")
		if i == 10:
			Input.action_release("up")
		race._physics_process(1.0 / FPS)
		if i == 7:
			print("TURTLE INPUT pressed: buffered=%s buf_delay=%.2f can_leap=%s leap_active=%s" % [
				str(race._buffered_ready("up")), race._buf_delay,
				race.turtle.can_leap(), race.turtle.leap_active])
		if i == 12:
			print("AFTER INPUT leap_count=%d leap_active=%s pending=%s state=%s accidental=%s" % [
				race.turtle.leap_count, race.turtle.leap_active,
				str(race.turtle.leap_pending), race.turtle.state,
				GameManager.accident_state])
	print("RESULT leap_count=%d" % race.turtle.leap_count)
	print("STAGE79 SWITCH JUMP: " + ("PASS" if race.turtle.leap_count > 0 else "FAIL"))
	get_tree().quit(0 if race.turtle.leap_count > 0 else 1)
