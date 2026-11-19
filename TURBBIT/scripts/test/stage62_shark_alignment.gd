extends Node
## 鲨群咬点对齐：跟踪后的 tx 必须同时是锁定圈和攻击矩形的位置；
## 全局弹开锁不能吞掉鲨鱼判定。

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
	race.turtle.reset(Vector2(850.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	GameManager.accident_state = "NONE"
	GameManager.last_mistake_role = ""
	race.hazard_cooldown = 0.0
	race._shark_pack["shark6"]["phase"] = "CIRCLE"
	race._shark_pack["shark6"]["t"] = 0.0
	race._shark_pack_entry_seen = true
	race._pack_reset_actors()

	for i in 90:
		race._tick_shark_pack(1.0 / FPS)
		if String(race._pack_actor("leader").get("phase", "")) == "WARN":
			break
	var leader: Dictionary = race._pack_actor("leader")
	await _capture("stage62_shark_warn")
	var base_tx: float = float(leader.get("tx", 0.0))
	race.turtle.position.x += 300.0
	for i in 5:
		race._tick_shark_pack(1.0 / FPS)
	var moved: float = float(leader.get("tx", 0.0)) - base_tx
	# 2026-11-19 再改：鲨鱼改成“固定锁定咬点”，预警期间 tx 不再跟随玩家。
	_check("tracking_limited", is_equal_approx(moved, 0.0),
		"moved=%.1f tx=%.1f target=%.1f" % [moved, float(leader.get("tx", 0.0)),
			race._pack_target_x(leader)])
	_check("reticle_uses_tx",
		is_equal_approx(race._pack_strike_point(leader).x, float(leader.get("tx", 0.0))),
		"reticle=%s tx=%.1f" % [str(race._pack_strike_point(leader)),
			float(leader.get("tx", 0.0))])

	# 起手后攻击矩形必须和 tx 同一条竖线。
	race._begin_pack_attack(leader)
	var strike: Rect2 = leader.get("strike_rect", Rect2())
	leader["phase"] = "HOLD"
	leader["rect"] = strike
	_check("strike_rect_uses_tx",
		is_equal_approx(strike.get_center().x, float(leader.get("tx", 0.0)))
		and is_equal_approx(race._pack_strike_point(leader).x, strike.get_center().x),
		"rect=%s tx=%.1f reticle=%s" % [str(strike), float(leader.get("tx", 0.0)),
			str(race._pack_strike_point(leader))])
	await _capture("stage62_shark_hold")

	# 全局弹开锁开着，也不能吞掉鲨鱼攻击。
	var thin: Dictionary = race._pack_actor("thin")
	thin["phase"] = "HOLD"
	thin["rect"] = Rect2(860.0, 130.0, 90.0, 236.0)
	thin["strike_rect"] = thin["rect"]
	race.turtle.reset(thin["rect"].get_center())
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.mark_riding()
	race._shark_attacks = [thin]
	race._bonk_lock_t = 1.2
	GameManager.accident_state = "NONE"
	GameManager.last_mistake_role = ""
	race._check_shark_attacks(1.0 / FPS)
	_check("shark_not_swallowed_by_bonk_lock",
		GameManager.last_mistake_role == "turtle",
		"role=%s accident=%s lock=%.1f" % [GameManager.last_mistake_role,
			GameManager.accident_state, race._bonk_lock_t])

	print("STAGE62 SHARK ALIGNMENT: "
		+ ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	race.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	img.save_png("%s/%s.png" % [dir, name])
	print("CAPTURE " + name)


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("  ok   " + name + "  " + detail)
	else:
		failures.append(name)
		print("  FAIL " + name + "  " + detail)
