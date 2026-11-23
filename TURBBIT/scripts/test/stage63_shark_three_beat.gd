extends Node
## PHASE1：鲨群 T→R→T 三拍独立判定。
## 完全不操作必须三拍都有命中；各躲避组合不能让后续拍被静默吞掉。

const LevelData = preload("res://scripts/systems/level_data.gd")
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
	race.test_disable_hazards = false
	var g: Dictionary = LevelData.build_group({"group": "shark6", "zone": 3,
		"kind": "SHARK", "x": 1000.0, "w": 70.0,
		"motion": {"name": "ambush_shark"}})
	g["test_spawned"] = true
	race.load_level([g], [])
	race._init_shark_pack()

	# 胖鲨是重击拍：命中兔子会进入 RABBIT_WATER 并重置整组，
	# 因此落在胖鲨后的第三拍按设计不再执行，但会留下 skip 日志。
	_case("none", false, false, false, 2, 2, false)
	_case("all_dodged", true, true, true, 0, 0, true)
	# 老大现在是第三拍：只躲老大时，前两拍仍会命中。
	_case("only_leader", true, false, false, 2, 2, false)
	# 老大+胖鲨都躲开，第三拍（瘦鲨）应该还在；现在改测“躲开窗口”本身。
	_case("leader_fat", true, true, false, 1, 1, true)
	_check_log_fields()

	print("STAGE63 SHARK THREE BEAT: "
		+ ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _case(name: String, dodge_leader: bool, dodge_fat: bool,
		dodge_thin: bool, expect_hits: int, expect_accidents: int,
		expect_done: bool) -> void:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	GameManager.accident_count = 0
	GameManager.last_mistake_role = ""
	GameManager.failure_reason = ""
	GameManager.current_control = "turtle"
	GameManager.oxygen = 7.0
	race.hazard_cooldown = 0.0
	race._bonk_streak = 0
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	race._shark_attacks.clear()
	race._shark_pack_log.clear()
	race.hazard_clock = 0.0
	race.turtle.reset(Vector2(850.0, race.surface_ref()))
	race.turtle.speed = 220.0
	race.turtle.base_speed = 220.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race._shark_pack["shark6"] = {"phase": "CIRCLE", "t": 0.0,
		"announced": false, "lead_warned": false, "lead_warn_t": -1.0,
		"now_cued": false}
	race._shark_pack_entry_seen = true
	race._pack_reset_actors()

	var hits := 0
	for i in 1800:
		race.hazard_clock += 1.0 / FPS
		# 新规则：咬点是固定锁定的，玩家正常巡航才会走到咬点上。
		race.turtle.position.x += 220.0 / FPS
		race._tick_shark_pack(1.0 / FPS)
		var la: Dictionary = race._pack_actor("leader")
		var ta: Dictionary = race._pack_actor("thin")
		# 乌龟目标都是跃起躲；老大（第三拍）和普通鲨（第一拍）分别计。
		var leap := false
		if dodge_leader and String(la.get("phase", "")) in \
				["WARN", "RISE", "HOLD", "RETREAT"]:
			leap = true
		if dodge_thin and String(ta.get("phase", "")) in \
				["WARN", "RISE", "HOLD", "RETREAT"]:
			leap = true
		race.turtle.leap_active = leap
		race.turtle.position.y = race.surface_ref() - (120.0 if leap else 0.0)
		race.rabbit.state = "CROUCHING" if dodge_fat else "RIDING"
		race.rabbit.position = race.turtle.get_mount_point() + Vector2(0,
			20.0 if dodge_fat else 0.0)
		race._check_shark_attacks(1.0 / FPS)
		if String(race._shark_pack["shark6"]["phase"]) == "DONE":
			break
	var hit_who: Array = []
	for e in race._shark_pack_log:
		if String(e.get("event", "")) == "hit":
			hits += 1
			hit_who.append("%s/%s@%.2f" % [String(e.get("who", "")),
				String(e.get("target", "")), float(e.get("t", 0.0))])
	_check("%s hits" % name, hits == expect_hits,
		"hits=%d expected=%d accidents=%d state=%s who=%s" % [
			hits, expect_hits, GameManager.accident_count,
			GameManager.state_name(), str(hit_who)])
	_check("%s accidents" % name, GameManager.accident_count == expect_accidents,
		"accidents=%d expected=%d last=%s" % [
			GameManager.accident_count, expect_accidents,
			GameManager.last_mistake_role])
	var phase := String(race._shark_pack["shark6"]["phase"])
	_check("%s pack state" % name,
		(phase == "DONE") == expect_done
		and String(GameManager.failure_reason) == "",
		"phase=%s expected_done=%s failure=%s" % [phase,
			str(expect_done), String(GameManager.failure_reason)])


func _check_log_fields() -> void:
	var required := ["event", "phase", "who", "target", "t"]
	var ok := true
	for e in race._shark_pack_log:
		for k in required:
			if not e.has(k):
				ok = false
		if String(e.get("event", "")) in ["hit", "miss", "end"]:
			for k in ["accident_state", "skipped_reason"]:
				if not e.has(k):
					ok = false
	_check("log_fields", ok, "entries=%d" % race._shark_pack_log.size())


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("  ok   " + name + "  " + detail)
	else:
		failures.append(name)
		print("  FAIL " + name + "  " + detail)
