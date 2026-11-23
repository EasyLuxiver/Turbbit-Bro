extends Node
## 河豚视觉碰撞：把乌龟/兔子放到河豚位置，确认接触即进入事故/命中。
const LevelData = preload("res://scripts/systems/level_data.gd")
var is_runner := false
var race: Node

func _ready() -> void:
	if not is_runner:
		var runner := Node.new(); runner.set_script(get_script())
		runner.set("is_runner", true); get_tree().root.add_child.call_deferred(runner); return
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await _run()

func _run() -> void:
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 6: await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false; race.test_no_finish = true
	race.test_disable_hazards = false; race.test_no_lessons = true
	var g := LevelData.build_group({"group":"probe_puffer","zone":1,"kind":"SURFACE_ROCK","x":1200.0,"w":120.0,"identity":"sea_rock"})
	race.load_level([g], [])
	race.hazard_clock = 0.0
	race.turtle.reset(Vector2(1200.0, race.surface_ref()))
	race.turtle.base_speed = 0.0; race.turtle.speed = 0.0
	race.rabbit.reset(); race.rabbit.attach(race.turtle.get_mount_point()); race.mount.reset(); race.mount.mark_riding()
	GameManager.current_control = "rabbit"; GameManager.accident_state = "NONE"
	race.hit_roles.clear(); race.hit_groups.clear(); race.hazard_cooldown = 0.0
	race._check_hazards()
	print("PUFFER RECT base=%s off=%s wave_t=%.2f" % [str(g["rects"][0]), str(race.hazard_offset(g)), race._wave_t])
	print("PUFFER HIT accident=%s roles=%s rabbit=%s rect=%s" % [GameManager.accident_state,
		str(race.hit_roles), str(race.rabbit.get_body_rect()), str(race.hazard_rect_live(g,0))])
	var ok: bool = GameManager.accident_state != "NONE" or not race.hit_roles.is_empty()
	print("PUFFER HIT: " + ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
