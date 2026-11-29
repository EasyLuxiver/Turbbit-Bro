extends Node
## 单只鲨鱼碰撞全面取证：
## 1) 非 LUNGE 相位绝不判伤（隐形实体）
## 2) LUNGE 逐帧：游戏判定必须等于“鱼身掩码 × 乌龟形状”的几何真相
## 3) 260 px 外不判；跃起的壳不判
## 用法：Godot_v4.7-stable_win64_console.exe --headless --path TURBBIT res://scenes/shark_collision_probe.tscn

const RACE := preload("res://scenes/race.tscn")

var race
var failures: Array = []


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	var tested := 0
	var phase_safe := 0
	var agree := 0
	var far_safe := 0
	var leap_safe := 0
	var gi := 0
	for g in race.hazard_groups:
		if String(g.get("kind", "")) != "SHARK":
			continue
		gi += 1
		print("SHARKTEST begin ", String(g.get("group", "")))
		var key := String(g.get("group", ""))
		# shark6 的碰撞归三只实体鲨群管，这里只测单只伏击鲨。
		if key == "shark6":
			continue
		if not race._is_ambush(g):
			continue
		var live: Rect2 = race.hazard_rect_live(g, 0)
		var cx := live.get_center().x
		# 1) 非 LUNGE 相位：壳贴在鱼身上也不能判
		for ph in ["TELEGRAPH", "RETREAT", "DOWN", "DONE"]:
			race._ambush[key] = {"phase": ph, "t": 0.05}
			race.turtle.reset(Vector2(cx, Tuning.NEUTRAL_DEPTH))
			_reset_gates()
			race._check_hazards()
			if race.hit_roles.has(key) or race._hitstop_t > 0.0:
				failures.append("%s hit during %s" % [key, ph])
			else:
				phase_safe += 1
		# 2) LUNGE 逐帧：判定 == 几何真相
		for i in 8:
			var tt := float(i) / 18.0 * Tuning.SHARK_LUNGE_TIME
			race._ambush[key] = {"phase": "LUNGE", "t": tt}
			var live2: Rect2 = race.hazard_rect_live(g, 0)
			var box: Rect2 = race._single_shark_dash_rect(g, live2)
			if box.size.x <= 0.0:
				continue
			var ty := clampf(box.get_center().y, Tuning.NEUTRAL_DEPTH, 600.0)
			race.turtle.reset(Vector2(box.get_center().x, ty))
			_reset_gates()
			var shape: Rect2 = race.turtle.get_body_rect().merge(
				race._turtle_head_rect())
			var expect: bool = race._single_shark_hits(g, live2, shape)
			race._check_hazards()
			var got: bool = race.hit_roles.has(key) or race._hitstop_t > 0.0
			if got == expect:
				agree += 1
			else:
				failures.append("%s t=%.2f judge=%s geom=%s" % [key, tt, got, expect])
			# 2b) 260 px 外
			race.turtle.reset(Vector2(box.get_center().x + 260.0,
				Tuning.NEUTRAL_DEPTH))
			_reset_gates()
			race._check_hazards()
			if race.hit_roles.has(key) or race._hitstop_t > 0.0:
				failures.append("%s t=%.2f hit from 260 px" % [key, tt])
			else:
				far_safe += 1
		# 3) 跃起：壳抬 LEAP_HEIGHT
		race._ambush[key] = {"phase": "LUNGE", "t": Tuning.SHARK_LUNGE_TIME * 0.5}
		var live3: Rect2 = race.hazard_rect_live(g, 0)
		var box3: Rect2 = race._single_shark_dash_rect(g, live3)
		if box3.size.x > 0.0:
			race.turtle.reset(Vector2(box3.get_center().x,
				Tuning.NEUTRAL_DEPTH - Tuning.LEAP_HEIGHT))
			race.turtle.leap_active = true
			_reset_gates()
			race._check_hazards()
			if race.hit_roles.has(key) or race._hitstop_t > 0.0:
				failures.append("%s hit a leaping turtle" % key)
			else:
				leap_safe += 1
			race.turtle.leap_active = false
		tested += 1
	print("SHARKTEST groups=%d phase_safe=%d judge_geom_agree=%d far_safe=%d leap_safe=%d"
		% [tested, phase_safe, agree, far_safe, leap_safe])
	if failures.is_empty():
		print("SHARK COLLISION PROBE: PASS")
	else:
		print("SHARK COLLISION PROBE: FAIL")
		for f in failures.slice(0, 10):
			print("  - ", f)
	get_tree().quit(0 if failures.is_empty() else 1)


func _reset_gates() -> void:
	race.hit_roles.clear()
	race._hitstop_t = 0.0
	race._bonk_lock_t = 0.0
	race._bounce_cd = 0.0
	race._bonk_anim_active = false
	race._bonk_streak = 0
	race._bonk_level = 0
	GameManager.accident_state = "NONE"
	GameManager.state = GameManager.GameState.RUNNING
	race.mount.state = "RIDING"
	race.rabbit.state = "RIDING"
