extends Node
## 鲨鱼三拍契约：不操作必中；每拍在窗口内做对动作必躲；三种速度一致。

const LevelData = preload("res://scripts/systems/level_data.gd")
const FPS := 60.0
var is_runner := false
var race: Node
var failures: Array[String] = []

func _ready() -> void:
	if not is_runner:
		var r := Node.new(); r.set_script(get_script()); r.set("is_runner", true)
		get_tree().root.add_child.call_deferred(r); return
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await _run()

func _run() -> void:
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 5: await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_no_finish = true
	var g: Dictionary = LevelData.build_group({"group": "shark6", "zone": 3,
		"kind": "SHARK", "x": 1000.0, "w": 70.0,
		"motion": {"name": "ambush_shark"}})
	g["test_spawned"] = true
	race.load_level([g], [])
	race._init_shark_pack()
	for speed in [220.0, 240.0, 260.0]:
		var idle: int = _case(speed, false)
		var dodge: int = _case(speed, true)
		_check("speed_%d_idle_hits" % int(speed), idle >= 1, "hits=%d log=%s" % [idle, _log_tail()])
		_check("speed_%d_all_dodged" % int(speed), dodge == 0, "hits=%d" % dodge)
	_test_interrupt_resume()
	print("STAGE78 SHARK CONTRACT: " + ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)

## 被打断后不能整组消失：已经打过的一拍跳过，恢复后接下一拍；
## 从未入场的鲨群仍然允许因为玩家跑过而放弃。
func _test_interrupt_resume() -> void:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.current_control = "turtle"
	race.turtle.reset(Vector2(1600.0, race.surface_ref()))
	race.turtle.speed = 220.0
	race.turtle.base_speed = 220.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._shark_attacks.clear()
	race._shark_pack_entry_seen = true
	race._pack_reset_actors()
	race._shark_pack["shark6"] = {"phase": "LEAD_LUNGE", "t": 0.0,
		"announced": true, "lead_warned": true, "lead_warn_t": 0.0,
		"now_cued": true}
	GameManager.accident_state = "TURTLE_REEF"
	race._tick_shark_pack(1.0 / FPS)
	var resumed := String(race._shark_pack["shark6"]["phase"])
	_check("interrupt_skips_leader_beat", resumed == "SAFE1", "phase=" + resumed)
	GameManager.accident_state = "NONE"
	var saw_fat := false
	for i in 120:
		race.hazard_clock += 1.0 / FPS
		race._tick_shark_pack(1.0 / FPS)
		var ph := String(race._shark_pack["shark6"]["phase"])
		if ph in ["GAP1", "FAT_LUNGE"]:
			saw_fat = true
			break
	_check("interrupt_pack_continues", saw_fat,
		"phase=" + String(race._shark_pack["shark6"]["phase"]))
	# 入场标记为 false 时保留旧规则：跑过整组就放弃。
	race._shark_pack_entry_seen = false
	race.turtle.position.x = 2600.0
	race._shark_pack["shark6"] = {"phase": "CIRCLE", "t": 0.0,
		"announced": false, "lead_warned": false, "lead_warn_t": -1.0,
		"now_cued": false}
	race._tick_shark_pack(1.0 / FPS)
	_check("never_entered_pack_drops",
		String(race._shark_pack["shark6"]["phase"]) == "DONE",
		"phase=" + String(race._shark_pack["shark6"]["phase"]))
	GameManager.accident_state = "NONE"


func _case(speed: float, dodge: bool) -> int:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	GameManager.accident_count = 0
	GameManager.current_control = "turtle"
	race.hazard_cooldown = 0.0
	race._bonk_streak = 0
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	race._shark_attacks.clear()
	race._shark_pack_log.clear()
	race.hazard_clock = 0.0
	race.turtle.reset(Vector2(850.0, race.surface_ref()))
	race.turtle.speed = speed
	race.turtle.base_speed = speed
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._shark_pack["shark6"] = {"phase": "CIRCLE", "t": 0.0,
		"announced": false, "lead_warned": false, "lead_warn_t": -1.0,
		"now_cued": false}
	race._shark_pack_entry_seen = true
	race._pack_reset_actors()
	for i in 1800:
		race.hazard_clock += 1.0 / FPS
		race.turtle.position.x += speed / FPS
		race._tick_shark_pack(1.0 / FPS)
		var la: Dictionary = race._pack_actor("leader")
		var fa: Dictionary = race._pack_actor("fat")
		var ta: Dictionary = race._pack_actor("thin")
		var fat_active := String(fa.get("phase", "")) in ["WARN", "RISE", "HOLD", "RETREAT"]
		if dodge:
			var active := String(la.get("phase", "")) in ["WARN", "RISE", "HOLD", "RETREAT"] \
				or String(ta.get("phase", "")) in ["WARN", "RISE", "HOLD", "RETREAT"]
			race.turtle.leap_active = active
			race.rabbit.state = "CROUCHING" if fat_active else "RIDING"
		else:
			race.turtle.leap_active = false
			race.rabbit.state = "RIDING"
		race.turtle.position.y = race.surface_ref() - (
			120.0 if race.turtle.leap_active else 0.0)
		race.rabbit.position = race.turtle.get_mount_point() + Vector2(0,
			20.0 if race.rabbit.state == "CROUCHING" else 0.0)
		race._check_shark_attacks(1.0 / FPS)
		if String(race._shark_pack["shark6"]["phase"]) == "DONE":
			break
	var hits := 0
	for e in race._shark_pack_log:
		if String(e.get("event", "")) == "hit":
			hits += 1
	_last_log = race._shark_pack_log.duplicate()
	return hits

var _last_log: Array = []
func _log_tail() -> String:
	return str(_last_log)
func _run_case_verbose() -> void:
	pass


func _check(name: String, ok: bool, detail: String) -> void:
	if ok: print("  ok   " + name + "  " + detail)
	else:
		failures.append(name); print("  FAIL " + name + "  " + detail)
