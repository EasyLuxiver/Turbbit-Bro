extends Node
## 制作人对抗测试：救援接触、实体内部重叠、carry 穿实体、相邻障碍。
## 目标不是“再撞一次”，而是覆盖状态叠加和方向反转。

const LevelData = preload("res://scripts/systems/level_data.gd")
const Tuning = preload("res://scripts/systems/tuning.gd")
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
	race.test_no_mischief = true
	race.test_no_finish = true
	race.test_no_lessons = true
	race.test_disable_hazards = true
	race.load_level([], [])

	_case_rescue_sink_only()
	_case_rescue_requires_touch()
	_case_space_does_not_lift_early()
	_case_space_chase_catches_on_contact()
	_case_rabbit_gate_side_push()
	_case_turtle_gate_from_right()
	_case_carry_through_gate()
	_case_carry_ahead_completes()
	_case_adjacent_walls_block()

	print("STAGE60 ADVERSARIAL: " + ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)


func _base() -> void:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	GameManager.current_control = "turtle"
	GameManager.oxygen = 8.0
	GameManager.failure_reason = ""
	GameManager.failure_role = ""
	race.hazard_groups = []
	race.test_disable_hazards = true
	race.turtle.reset(Vector2(900.0, race.surface_ref()))
	race.turtle.speed = 220.0
	race.turtle.base_speed = 220.0
	race.turtle.speed_cap = 1.0e9
	race.turtle.catch_target_y = -1.0
	race.rabbit.reset()
	race.rabbit.state = "FALLING_WATER"
	race.rabbit.velocity = Vector2.ZERO
	race.mount.reset()
	race._catch_active = false
	race._catch_t = 0.0
	race._catch_target = Vector2.ZERO
	race.rescue_last_result = ""
	race.rescue_last_reason = ""
	race.rescue_auto_blocked_t = 0.0
	race.carry_kind = ""
	race.carry_t = 0.0
	race.carry_dur = 0.0
	race._sleep_fall_requires_space = false
	race._sleep_lock_catch = false
	race.rabbit_stun = 0.0
	race.rabbit_grace = 0.0
	race.turtle_grace = 0.0
	race.emergency_timer = 0.0


func _water_at(offset: Vector2) -> void:
	race.rabbit.position = race.turtle.get_mount_point() + offset
	race.rabbit.state = "FALLING_WATER"
	race.rabbit.velocity = Vector2.ZERO
	race.rescue_prev_pos = race.rabbit.position
	race.mount.mark_rescue_active(3.2)
	GameManager.accident_state = "RABBIT_WATER"


func _case_rescue_sink_only() -> void:
	_base()
	# 兔子在壳下方 160 px、横向也错开：SPACE 没按之前不许被抬起。
	_water_at(Vector2(120.0, 160.0))
	var y0: float = race.rabbit.position.y
	for i in 30:
		race._tick_recovery(1.0 / FPS)
	var still_water: bool = String(race.mount.state) == "RESCUE_ACTIVE"
	var sank: bool = race.rabbit.position.y >= y0 - 0.1
	_check("rescue_sinks_before_contact", still_water and sank,
		"mount=%s y %.1f -> %.1f" % [String(race.mount.state), y0,
			race.rabbit.position.y])


func _case_rescue_requires_touch() -> void:
	_base()
	# 旧的大框会把这种“横向差 110 px”也算接住，必须先确认现在不会。
	_water_at(Vector2(110.0, 30.0))
	var caught_early := false
	for i in 60:
		race._tick_recovery(1.0 / FPS)
		if String(race.rescue_last_result) == "caught":
			caught_early = true
			break
	_check("rescue_no_wide_box", not caught_early,
		"result=%s mount=%s" % [String(race.rescue_last_result),
			String(race.mount.state)])
	# 真正贴住壳顶才接。
	_base()
	_water_at(Vector2(0.0, Tuning.RESCUE_CHASE_DY))
	race._tick_recovery(1.0 / FPS)
	_check("rescue_touch_catches", String(race.rescue_last_result) == "caught"
		and String(race.mount.state) == "CARRYING",
		"result=%s mount=%s rabbit=%s turtle=%s" % [
			String(race.rescue_last_result), String(race.mount.state),
			str(race.rabbit.get_body_rect()), str(race.turtle.get_body_rect())])


func _case_space_does_not_lift_early() -> void:
	_base()
	_water_at(Vector2(300.0, 120.0))
	race._catch_active = true
	race._catch_t = 2.2
	var prev_y: float = race.rabbit.position.y
	var early_lift := false
	var caught := false
	for i in 150:
		race._tick_bro_catch(1.0 / FPS)
		race.turtle.tick(1.0 / FPS, false, false, 0.0, false)
		race._tick_recovery(1.0 / FPS)
		if race.rabbit.position.y < prev_y - 0.5:
			early_lift = true
		prev_y = race.rabbit.position.y
		if String(race.rescue_last_result) == "caught":
			caught = true
			break
	_check("space_no_lift_before_contact", caught and not early_lift,
		"caught=%s early_lift=%s mount=%s" % [str(caught), str(early_lift),
			String(race.mount.state)])


func _case_space_chase_catches_on_contact() -> void:
	_base()
	_water_at(Vector2(280.0, 110.0))
	race._catch_active = true
	race._catch_t = 2.2
	var caught := false
	var overlap_at_catch := false
	var frames := 0
	for i in 180:
		frames = i
		var pre_overlap: bool = race.rabbit.get_body_rect().grow(6.0) \
			.intersects(race.turtle.get_body_rect().grow(6.0))
		race._tick_bro_catch(1.0 / FPS)
		race.turtle.tick(1.0 / FPS, false, false, 0.0, false)
		race._tick_recovery(1.0 / FPS)
		if String(race.rescue_last_result) == "caught":
			caught = true
			overlap_at_catch = pre_overlap \
				or race.rabbit.get_body_rect().grow(6.0) \
					.intersects(race.turtle.get_body_rect().grow(6.0))
			break
	_check("space_chase_contacts", caught and overlap_at_catch,
		"caught=%s overlap=%s frame=%d mount=%s" % [str(caught),
			str(overlap_at_catch), frames, String(race.mount.state)])


func _case_rabbit_gate_side_push() -> void:
	_base()
	var gate: Dictionary = LevelData.build_group({"group": "gate_adv", "zone": 3,
		"kind": "DIVE_GATE", "x": 1200.0, "w": 180.0})
	race.hazard_groups = [gate]
	race.test_disable_hazards = false
	var gr: Rect2 = gate["rects"][0]
	# 从右侧贴进去，最近出口在右边；不能被“优先吸顶”拉到闸顶。
	race.rabbit.position = Vector2(gr.end.x - 12.0, gr.position.y + 90.0)
	race.rabbit.state = "FALLING"
	race.rabbit.velocity = Vector2(-40.0, 0.0)
	var y0: float = race.rabbit.position.y
	race._resolve_rabbit_solid()
	var clear := true
	for r in gate["rects"]:
		if race.rabbit.get_body_rect().intersects(r):
			clear = false
	_check("rabbit_gate_side_exit", clear
		and absf(race.rabbit.position.y - y0) <= 80.0,
		"rabbit=%s y %.1f -> %.1f" % [str(race.rabbit.get_body_rect()), y0,
			race.rabbit.position.y])


func _case_turtle_gate_from_right() -> void:
	_base()
	var gate: Dictionary = LevelData.build_group({"group": "gate_adv2", "zone": 3,
		"kind": "DIVE_GATE", "x": 1200.0, "w": 180.0})
	race.hazard_groups = [gate]
	race.test_disable_hazards = false
	var gr: Rect2 = gate["rects"][0]
	# 恶意测试：从右侧压进闸体。不能被推到闸体左边（跨过整块闸）。
	race.turtle.reset(Vector2(gr.end.x - 18.0, gr.get_center().y))
	race._bonk_anim_active = false
	race._bonk_lock_t = 0.0
	race._resolve_turtle_solid()
	var clear: bool = not race.turtle.get_body_rect().intersects(gr)
	var right_side: bool = race.turtle.position.x > gr.get_center().x
	_check("turtle_gate_right_exit", clear and right_side,
		"x=%.1f gate=[%.1f,%.1f] clear=%s" % [race.turtle.position.x,
			gr.position.x, gr.end.x, str(clear)])


func _case_carry_through_gate() -> void:
	_base()
	var gate: Dictionary = LevelData.build_group({"group": "gate_adv3", "zone": 3,
		"kind": "DIVE_GATE", "x": 1200.0, "w": 180.0})
	race.hazard_groups = [gate]
	race.test_disable_hazards = false
	var gr: Rect2 = gate["rects"][0]
	race.turtle.reset(Vector2(gr.end.x + 140.0, gr.get_center().y))
	race.rabbit.reset()
	race.rabbit.position = Vector2(gr.position.x - 90.0, gr.get_center().y)
	race.rabbit.state = "FALLING_WATER"
	race.carry_from = race.rabbit.position
	race.carry_t = 0.0
	race.carry_dur = 0.45
	race.carry_kind = "rescue"
	race.carry_real_catch = false
	race.mount.mark_carrying(0.45)
	var clear := true
	for i in 24:
		race._tick_carry(1.0 / FPS)
		race._resolve_rabbit_solid()
		for r in gate["rects"]:
			if race.rabbit.get_body_rect().intersects(r):
				clear = false
	_check("carry_not_stuck_in_gate", clear,
		"rabbit=%s gate=%s carry=%s" % [str(race.rabbit.get_body_rect()),
			str(gr), String(race.carry_kind)])


func _case_carry_ahead_completes() -> void:
	_base()
	# 兔子在壳前面很远处被接住，随后乌龟停下：carry 不能永远停在 CARRYING。
	race.turtle.reset(Vector2(900.0, 300.0))
	race.turtle.speed = 0.0
	race.turtle.base_speed = 0.0
	race.rabbit.reset()
	race.rabbit.position = Vector2(1080.0, 340.0)
	race.rabbit.state = "FALLING_WATER"
	race.carry_from = race.rabbit.position
	race.carry_t = 0.0
	race.carry_dur = 0.42
	race.carry_kind = "rescue"
	race.carry_real_catch = true
	race.mount.mark_carrying(0.42)
	var riding := false
	for i in 120:
		race._tick_carry(1.0 / FPS)
		if String(race.mount.state) == "RIDING":
			riding = true
			break
	_check("carry_ahead_completes", riding,
		"mount=%s rabbit=%s turtle=%s carry_t=%.2f" % [
			String(race.mount.state), str(race.rabbit.position),
			str(race.turtle.position), race.carry_t])


func _case_adjacent_walls_block() -> void:
	_base()
	var w1: Dictionary = LevelData.build_group({"group": "wall_adv1", "zone": 3,
		"kind": "HIGH_WALL", "x": 1200.0, "w": 30.0})
	var w2: Dictionary = LevelData.build_group({"group": "wall_adv2", "zone": 3,
		"kind": "HIGH_WALL", "x": 1320.0, "w": 30.0})
	race.hazard_groups = [w1, w2]
	race.test_disable_hazards = false
	# 第一面墙弹回后 1.2 s 锁仍开着；实体推出不能把乌龟送过第二面墙。
	race.turtle.reset(Vector2(1210.0, 300.0))
	race._bonk_anim_active = false
	race._bonk_lock_t = 1.2
	race._resolve_turtle_solid()
	var blocked := true
	for g in [w1, w2]:
		for r in g["rects"]:
			if race.turtle.get_body_rect().intersects(r):
				blocked = false
	_check("adjacent_walls_do_not_tunnel", blocked,
		"turtle=%s w1=%s w2=%s" % [str(race.turtle.get_body_rect()),
			str(w1["rects"][0]), str(w2["rects"][0])])


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("  ok   " + name + "  " + detail)
	else:
		failures.append(name)
		print("  FAIL " + name + "  " + detail)
