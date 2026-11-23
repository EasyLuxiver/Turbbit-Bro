extends Node
## 测量 shark6 三拍结束时的前进了多少，和 rock8 的相对距离比较。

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
	for i in 5:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	var g := LevelData.build_group({"group": "shark6", "zone": 3, "kind": "SHARK",
		"x": 1000.0, "w": 70.0, "motion": {"name": "ambush_shark"}})
	g["test_spawned"] = true
	race.load_level([g], [])
	race.turtle.reset(Vector2(400.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._shark_pack["shark6"]["phase"] = "CIRCLE"
	race._shark_pack["shark6"]["t"] = 0.0
	race._shark_pack_entry_seen = true
	var fps := 60.0
	for i in 900:
		race.turtle.position.x += 260.0 / fps
		race._tick_shark_pack(1.0 / fps)
		if String(race._shark_pack["shark6"]["phase"]) == "DONE":
			break
	var advance: float = race.turtle.position.x - 1000.0
	# 正式 rock8 相对 shark6 组的距离：36600 - 34218.9 = 2381.1
	print("PACK GAP end_advance=%.1f rock8_relative=2381.1 gap=%.1f" % [
		advance, 2381.1 - advance])
	var ok := advance < 2381.1 - 250.0
	print("PACK GAP: " + ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
