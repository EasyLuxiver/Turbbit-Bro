extends Node
## REPRO 2: hold ↑ across SHIFT (common play: jump rabbit, switch, still holding).
## Tries four timings and logs which one leaves turtle unable to leap.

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


func _setup() -> void:
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_no_finish = true
	race.test_no_lessons = true
	race.test_no_mischief = true
	race.test_no_showtime = true
	var g: Dictionary = LevelData.build_group({"group": "wall1", "zone": 1,
		"kind": "HIGH_WALL", "x": 1600.0, "w": 30.0})
	race.load_level([g], [])
	race.world_end = 999999.0
	race.turtle.reset(Vector2(1200.0, race.surface_ref()))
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


func _run() -> void:
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 5:
		await get_tree().process_frame
	var results := {}
	for mode in ["hold_across", "hold_after", "release_after", "press_after"]:
		_setup()
		Input.action_release("up")
		# rabbit jump
		for i in 100:
			if i == 5:
				Input.action_press("up")
			if mode == "hold_across" and i == 18:
				GameManager.toggle_control()
			if mode in ["hold_after", "release_after", "press_after"] and i == 18:
				GameManager.toggle_control()
			if mode == "release_after" and i == 22:
				Input.action_release("up")
			if mode == "press_after" and i == 22:
				Input.action_release("up")
			if mode == "press_after" and i == 26:
				Input.action_press("up")
			if mode == "hold_after" and i == 22:
				# still held from the rabbit jump
				pass
			race._physics_process(1.0 / FPS)
		results[mode] = race.turtle.leap_count
		print("%s -> leap_count=%d (rabbit=%s mount=%s turtle_y=%.0f buf=%s)" % [
			mode, race.turtle.leap_count, race.rabbit.state, race.mount.state,
			race.turtle.position.y, str(race._buffered_ready("up"))])
		Input.action_release("up")
	var ok := true
	for k in results:
		if int(results[k]) <= 0:
			ok = false
	print("STAGE79B HOLD-UP-SHIFT: " + ("PASS" if ok else "FAIL") + " " + str(results))
	get_tree().quit(0 if ok else 1)
