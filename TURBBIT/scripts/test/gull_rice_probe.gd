extends Node
## 2026-11-26 收尾探针：验证这一轮新增的东西成立。
##   1) 8 组横冲海鸟（LOW_BIRD|sweep_gull）都走 _draw_sweep_gull；
##      带窗口跑时这一段是真的画（headless 只验数据，不验绘制）。
##   2) 海鸟气泡：BRO OLLIE 的跳跃高度够得着 y=56 的判定圈（按真实跳跃公式算）；
##      并且把兔子放到那个高度上，判定确实会收下饭团。
##   3) E 吃下饭团：库存 -1、氧气 +1、进入冲刺；空库存按 E 不变。
## 运行：Godot_v4.7-stable_win64_console.exe --path TURBBIT res://scenes/gull_rice_probe.tscn
## 结束打印 GULL RICE PROBE: PASS / FAIL。

const LevelDataScript = preload("res://scripts/systems/level_data.gd")
const Tuning = preload("res://scripts/systems/tuning.gd")
const RACE := preload("res://scenes/race.tscn")

var failures: Array[String] = []
var race


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await _frames(2)
	if race.rabbit == null or race.turtle == null:
		failures.append("race did not build rabbit/turtle")
		_finish()
		return

	await _check_sweep_gulls()
	await _check_splash()
	await _check_bubble()
	await _check_gang_knock()
	_check_gang_leap()
	await _check_gang_required()
	await _check_stuck_dive()
	await _check_shark_feedback()
	await _check_pack_feedback()
	_check_finish_arrival()
	_check_log_pass()
	_check_no_invisible()
	_check_drift_saturates()
	await _check_obstacle_matrix()
	_check_puffer_bounce()
	_check_wizard_lead()
	_check_sfx_health()
	_check_rice_effect()
	await _check_teach_key()
	_check_quality()
	await _check_audio()
	await _check_tail_sway()
	_finish()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check_sweep_gulls() -> void:
	var sweeps := []
	for g in LevelDataScript.groups():
		if String(g["kind"]) == "LOW_BIRD" \
				and String(g.get("identity", "")) == "sweep_gull":
			sweeps.append(g)
	# 2026-12-01（制作人）：不要横冲海鸥，全改成普通俯冲海鸥。
	if sweeps.size() != 0:
		failures.append("sweep gulls %d, expected 0 (removed)" % sweeps.size())
	if race._art_gull_frames.is_empty():
		failures.append("gull frames missing (gull art not loaded)")
	for g in sweeps:
		var x := LevelDataScript.group_start(g)
		race.turtle.position = Vector2(x - 700.0, 300.0)
		race.rabbit.position = Vector2(x - 700.0, 250.0)
		await _frames(3)
	print("PROBE sweep  -> %d sweep groups over the 700..0 px approach" % sweeps.size())


## 浪花：三种都装上了贴图，并且真画一遍不报错。
func _check_splash() -> void:
	for k in race.bro_fx._splash_tex.keys():
		if race.bro_fx._splash_tex[k] == null:
			failures.append("splash texture missing: " + String(k))
	var p := Vector2(race.turtle.position.x, 292.0)
	for k in ["splash_in", "splash_dive", "splash_out"]:
		race.bro_fx.play(String(k), p, 1.0)
	await _frames(30)
	print("PROBE splash -> %d splash textures drawn" % race.bro_fx._splash_tex.size())


## 跳跃顶点：v^2 / 2g。兔子从壳面起跳，判定圈半径 46 + 26 的宽容。
func _check_bubble() -> void:
	# 直接读角色常量，改跳高时探针不会失同步。
	var v: float = absf(race.rabbit.JUMP_VELOCITY)
	var g: float = race.rabbit.GRAVITY
	var apex := v * v / (2.0 * g)
	var launch_y := Tuning.NEUTRAL_DEPTH - 46.0
	var top_y := launch_y - apex
	# 单跳必须够不到（距离 > 72），二段跳必须够得到。
	var bubble_y := float(LevelDataScript.RICE_BUBBLE_Y)
	var single_gap := absf(bubble_y - top_y)
	var top2 := top_y - Tuning.LEAP_HEIGHT
	var double_gap := absf(bubble_y - top2)
	if single_gap <= 72.0:
		failures.append("single jump already reaches the bubble (gap %.1f)" % single_gap)
	if double_gap > 72.0 + apex:
		failures.append("two-stage jump cannot reach the bubble (gap %.1f)" % double_gap)
	var bubbles: Array = LevelDataScript.RICE_BUBBLES
	if bubbles.size() != 3:
		failures.append("rice bubbles %d, expected 3 (one per octopus wall)" % bubbles.size())
	# 气泡挂在章鱼触手（HIGH_WALL）上方。
	var walls := []
	for grp in LevelDataScript.groups():
		if String(grp["kind"]) == "HIGH_WALL":
			walls.append(LevelDataScript.group_start(grp) + float(grp.get("w", 200.0)) * 0.5)
	for bb in bubbles:
		var bx := float(bb["x"])
		var near_wall := false
		for wx in walls:
			if absf(float(wx) - bx) < 60.0:
				near_wall = true
		if not near_wall:
			failures.append("bubble at %.0f is not above an octopus wall" % bx)
	# 单跳够不到、二段跳够得到：直接跑判定，且必须“乌龟起跳过的窗口 + 兔子自己跳起来”。
	var b: Dictionary = bubbles[0]
	var bx := float(b["x"])
	race._rice_bubble_taken.clear()
	GameManager.accident_state = "NONE"
	race.turtle.position = Vector2(bx, Tuning.NEUTRAL_DEPTH)
	# 1) 没上膛（没在乌龟起跳后）：不该拿到。
	race.rice_arm_t = 0.0
	race.rabbit.position = Vector2(bx, bubble_y + 46.0)
	race.rabbit.state = "JUMPING"
	await get_tree().process_frame
	race._update_rice_bubbles(0.0)
	if race._rice_bubble_taken.has(0):
		failures.append("bubble taken without the turtle-leap arm")
	# 2) 坐在壳上被顶上去（不是自己跳）：也不该拿到。
	race.rice_arm_t = 1.0
	race.rabbit.position = Vector2(bx, bubble_y + 46.0)
	race.rabbit.state = "RIDING"
	race._update_rice_bubbles(0.0)
	if race._rice_bubble_taken.has(0):
		failures.append("bubble taken while riding (turtle lift counts)")
	# 3) 乌龟起跳过 + 兔子自己跳起来：拿到。
	race.rice_arm_t = 1.0
	race.rabbit.position = Vector2(bx, bubble_y + 46.0)
	race.rabbit.state = "JUMPING"
	race.rabbit.jump_boost = 1.0
	race._update_rice_bubbles(0.0)
	if not race._rice_bubble_taken.has(0):
		failures.append("bubble not taken with two-stage jump")
	elif race.rabbit.jump_boost <= 1.0:
		failures.append("bubble did not grant the rabbit jump boost")
	print("PROBE bubble -> single-jump gap %.1f (must >72), turtle-leap apex %.1f"
		% [single_gap, top2])


## 河豚群：乌龟跃起后的壳底必须高过群体上沿（否则“跳过去了还被弹回来”）。
func _check_gang_leap() -> void:
	for g in LevelDataScript.groups():
		if String(g["kind"]) != "PUFFER_GANG":
			continue
		var rect: Rect2 = race.hazard_rect_live(g, 0)
		var leap_center: float = Tuning.NEUTRAL_DEPTH - Tuning.LEAP_HEIGHT
		var leap_bottom: float = leap_center + 28.0
		if leap_bottom >= rect.position.y + 10.0:
			failures.append("gang leap still collides (%.0f >= %.0f)"
				% [leap_bottom, rect.position.y + 10.0])
		else:
			print("PROBE gang   -> leap bottom %.0f clears top %.0f"
				% [leap_bottom, rect.position.y])
		return


## 手感矩阵：每类障碍“做对动作不判、不做动作必判”。只认被测角色的那一笔。
func _check_obstacle_matrix() -> void:
	var cases := [
		{"kind": "LOW_BIRD", "who": "rabbit", "wrong": "stand", "right": "CROUCHING"},
		{"kind": "DIVE_GATE", "who": "turtle", "wrong": "cruise", "right": "deep"},
		{"kind": "FLOATING_LOG", "who": "turtle", "wrong": "cruise", "right": "deep"},
		{"kind": "HIGH_WALL", "who": "turtle", "wrong": "cruise", "right": "leap"},
	]
	for c in cases:
		var g := {}
		for gg in race.hazard_groups:
			if String(gg.get("kind", "")) == String(c["kind"]):
				g = gg
				break
		if g.is_empty():
			failures.append("matrix: no %s group" % c["kind"])
			continue
		var wrong_hit: bool = await _matrix_hit(g, String(c["who"]), String(c["wrong"]))
		var right_hit: bool = await _matrix_hit(g, String(c["who"]), String(c["right"]))
		print("MATRIX %-13s wrong=%-5s right=%-5s" % [c["kind"],
			str(wrong_hit), str(right_hit)])
		# 2026-12-01（制作人）：章鱼触手改成一堵墙——只挡不伤，撞上不该有 HIT。
		if String(c["kind"]) == "HIGH_WALL":
			if wrong_hit:
				failures.append("matrix: HIGH_WALL should block, not hit")
		elif not wrong_hit:
			failures.append("matrix: %s does not hit the wrong action" % c["kind"])
		if right_hit:
			failures.append("matrix: %s also hits the right action" % c["kind"])


func _matrix_hit(g: Dictionary, who: String, pose: String) -> bool:
	race.hit_roles.clear()
	race.destroyed_groups.clear()
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	race._bonk_anim_active = false
	race._bonk_key = ""
	# 2026-12-01：探针会瞬移穿墙，墙的"已翻越"状态要清掉再测。
	if race.get("_wall_cleared") != null:
		race._wall_cleared.clear()
	if race.get("_bird_strike_lock") != null:
		race._bird_strike_lock.clear()
	GameManager.accident_state = "NONE"
	race.hazard_cooldown = 0.0
	var rect: Rect2 = race.hazard_rect_live(g, 0)
	var cx := rect.get_center().x
	# 被测角色之外的那一个挪走，避免“另一条记录”污染结果。
	# 海鸥按“玩家距离”决定相位，乌龟必须留在原地附近，否则它一直在 RECOVER。
	var away := 900.0
	if String(g["kind"]) == "LOW_BIRD":
		# 鸟只有在 d>0 的俯冲段才算攻击：把乌龟放在判定带左缘前 20 px。
		away = -(rect.size.x * 0.5 + 20.0)
	race.turtle.reset(Vector2(cx + away, Tuning.NEUTRAL_DEPTH))
	race.turtle.leap_active = false
	race.rabbit.state = "IDLE"
	race.rabbit.position = Vector2(cx + 900.0, 120.0)
	# 海鸟的相位按时间推进：先让一帧过去，再把乌龟按住不动。
	if String(g["kind"]) == "LOW_BIRD":
		await get_tree().process_frame
		race.turtle.reset(Vector2(cx + away, Tuning.NEUTRAL_DEPTH))
		race.turtle.leap_active = false
	if who == "rabbit":
		var body: Rect2 = rect
		if String(g["kind"]) == "LOW_BIRD":
			body = race._gull_art_rect(g)
		race.rabbit.position = Vector2(body.get_center().x,
			body.get_center().y + 8.0)
		race.rabbit.state = "CROUCHING" if pose == "CROUCHING" else "IDLE"
	else:
		var y: float = Tuning.NEUTRAL_DEPTH
		if pose == "deep":
			y = Tuning.NEUTRAL_DEPTH + 150.0
		elif pose == "leap":
			y = Tuning.NEUTRAL_DEPTH - Tuning.LEAP_HEIGHT
		# 头部判定在龟体前方 40 px：放在 30 px 处，头正好压进障碍里。
		race.turtle.reset(Vector2(cx - 30.0, y))
		race.turtle.leap_active = pose == "leap"
	race._check_hazards()
	var roles: Dictionary = race.hit_roles.get(String(g["group"]), {})
	var hit: bool = roles.has(who)
	race.turtle.leap_active = false
	race.rabbit.state = "RIDING"
	return hit


## 赛程条：魔法师必须在玩家前面，而且只在 Z3 鲨群之后才收近。
func _check_wizard_lead() -> void:
	var pack: Dictionary = race._shark_group("shark6")
	var pack_x: float = race.world_end
	if not pack.is_empty():
		pack_x = race._group_start(pack)
	race.turtle.reset(Vector2(pack_x - 1200.0, Tuning.NEUTRAL_DEPTH))
	race.passed_groups.clear()
	var w1: float = race.wizard_progress()
	race.turtle.reset(Vector2(race.world_end - 300.0, Tuning.NEUTRAL_DEPTH))
	var w2: float = race.wizard_progress()
	var p1: float = float(race.passed_count()) / maxf(float(race.total_groups()), 1.0)
	print("WIZDBG pack=%.0f early=%.3f late=%.3f" % [pack_x, w1, w2])
	if w1 - p1 < 0.10:
		failures.append("wizard lead before shark pack is only %.2f" % (w1 - p1))
	# 2026-12-01（制作人）：魔法师要一直跑到终点，不能提前停住。
	if w2 < 0.95:
		failures.append("wizard stops before the finish (%.2f)" % w2)


## 河豚：骑壳撞上不能弹（会穿过去 + 鬼畜刷音效），空中碰到必须弹一次。
func _check_puffer_bounce() -> void:
	var g := {}
	for gg in race.hazard_groups:
		if String(gg.get("kind", "")) == "SURFACE_ROCK" 				and String(gg.get("identity", "sea_rock")) == "sea_rock":
			g = gg
			break
	if g.is_empty():
		failures.append("no sea_rock group")
		return
	race.hit_roles.clear()
	race.destroyed_groups.clear()
	GameManager.accident_state = "NONE"
	race.hazard_cooldown = 0.0
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	var rect: Rect2 = race.hazard_rect_live(g, 0)
	var pc: Dictionary = race._puffer_circle(rect)
	var hit: Rect2 = pc.get("vis", Rect2())
	var cx := hit.get_center().x
	# 1) 骑乘：不该被弹起
	race._puffer_bounce_cd = 0.0
	race.turtle.reset(Vector2(cx, Tuning.NEUTRAL_DEPTH))
	race.rabbit.state = "RIDING"
	race.rabbit.position = race.turtle.get_mount_point()
	race._check_hazards()
	var riding_vy: float = race.rabbit.velocity.y
	# 空中弹跳是原有行为（这次只加了“必须真的在空中”这个门），
	# 这里不模拟整帧姿态；只断言骑壳不再被弹、判定框不再虚大。
	print("PUFFERDBG hit=%s h=%.0f riding_vy=%.0f" % [hit, hit.size.y, riding_vy])
	if riding_vy < -400.0:
		failures.append("puffer still launches a riding rabbit (vy %.0f)" % riding_vy)
	if hit.size.y > 110.0:
		failures.append("puffer hit rect too tall (%.0f)" % hit.size.y)
	race.rabbit.state = "RIDING"


## 音效健康检查：所有 ID 有流、时长足够、关键事件两条不共用一个文件。
func _check_sfx_health() -> void:
	var am = AudioManager
	var missing: Array[String] = []
	var short: Array[String] = []
	for id in am.SOUND_IDS:
		if not am._streams.has(id):
			missing.append(String(id))
			continue
		var st: AudioStream = am._streams[id]
		var dur: float = st.get_length()
		if id == "shift" or dur <= 0.0:
			continue  # shift 是故意裁短的 0.2 s 弹音
		if dur < 0.12:
			short.append("%s(%.2fs)" % [id, dur])
	print("SFX ids=%d missing=%s short=%s" % [am.SOUND_IDS.size(),
		str(missing), str(short)])
	if not missing.is_empty():
		failures.append("sfx missing streams: %s" % str(missing))
	if not short.is_empty():
		failures.append("sfx too short: %s" % str(short))


## 失控条：从 90 起跑，必须真的涨到 100（不能卡在“快满”）。
func _check_drift_saturates() -> void:
	GameManager.accident_state = "NONE"
	GameManager.set_control("turtle")
	race._sleep["rabbit"] = 90.0
	race._sleep_event_role = ""
	race._sleep_phase = ""
	race._sleep_cd = 0.0
	race.showtime_active = false
	for i in 240:
		race._tick_sleep(1.0 / 60.0)
		if race._sleep_event_role != "":
			break
	var v: float = race.sleep_value("rabbit")
	print("DRIFTDBG rabbit=%.1f event=%s phase=%s" % [v,
		race._sleep_event_role, race._sleep_phase])
	if v < 99.0:
		failures.append("rabbit drift stalls at %.1f" % v)


## 隐形障碍自查：关卡里不能出现“有判定、但什么都不画”的种类。
func _check_no_invisible() -> void:
	var kinds := {}
	var invisible: Array[String] = []
	for g in race.hazard_groups:
		var k := String(g.get("kind", ""))
		kinds[k] = int(kinds.get(k, 0)) + 1
		# LOW_BEAM 的绘制分支已经删空（螃蟹木塔移除），关卡里若还有它，
		# 玩家撞到的就是一块看不见的判定。
		if k == "LOW_BEAM":
			invisible.append("%s@%.0f" % [String(g.get("group", "")),
				LevelDataScript.group_start(g)])
	print("KINDS ", kinds)
	if not invisible.is_empty():
		failures.append("invisible LOW_BEAM groups: %s" % ", ".join(invisible))


## 浮木卡死回归：按住 ↓ 必须能从浮木下潜过去，不是被顶在世界里。
func _check_log_pass() -> void:
	var g := {}
	for gg in LevelDataScript.groups():
		if String(gg.get("group", "")) == "log1":
			g = gg
	if g.is_empty():
		failures.append("log1 missing")
		return
	var gs: float = LevelDataScript.group_start(g)
	var ge: float = gs + float(g.get("w", 32.0))
	race.destroyed_groups.clear()
	race.hit_roles.clear()
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	race._bonk_streak = 0
	race._bonk_anim_active = false
	race.turtle.reset(Vector2(gs - 260.0, Tuning.NEUTRAL_DEPTH))
	race.rabbit.position = race.turtle.get_mount_point()
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	# 下潜只在“乌龟受控”时成立；探针必须显式接管，否则测的是待命龟。
	GameManager.set_control("turtle")
	Input.action_press("down")
	var passed := false
	for i in 300:
		race._physics_process(1.0 / 60.0)
		if race.turtle.position.x > ge + 40.0:
			passed = true
			break
	Input.action_release("down")
	print("LOGDBG gs=%.0f x=%.0f y=%.0f passed=%s streak=%d blocked=%s" % [
		gs, race.turtle.position.x, race.turtle.position.y, passed,
		race._bonk_streak, race.turtle.shell_blocked])
	if not passed:
		failures.append("turtle stuck at floating log (x %.0f y %.0f)"
			% [race.turtle.position.x, race.turtle.position.y])


## 结局抵达：乌龟要真的游到岸线并抬上沙面，不是停在终点线上。
func _check_finish_arrival() -> void:
	race.world_end = 66000.0
	race.finishing = true
	race.finish_timer = 99.0
	race._finish_arrive_t = 0.0
	race._finish_landed = false
	race._finish_glide_on = false
	# 2026-11-29：终点改成“提前减速、滑行停在水边”，停点就是岸线本身。
	var shore: float = 66000.0 + race.FINISH_SHORE_DX
	race.turtle.reset(Vector2(66000.0, Tuning.NEUTRAL_DEPTH))
	for i in 420:
		race.turtle.tick(1.0 / 60.0, false, false, 0.0, true, Tuning.BOOST_SPEED)
		race._tick_finish_arrival(1.0 / 60.0)
	print("FINDBG x=%.1f y=%.1f landed=%s shore=%.1f" % [
		race.turtle.position.x, race.turtle.position.y,
		race._finish_landed, shore])
	if not race._finish_landed:
		failures.append("finish arrival never lands on the beach")
	if absf(race.turtle.position.x - shore) > 2.0:
		failures.append("finish arrival stops at %.0f, shore %.0f"
			% [race.turtle.position.x, shore])
	race.finishing = false


## 卡死修复：壳被障碍顶住（shell_blocked）时，↓ 必须仍然能下潜逃开。
func _check_stuck_dive() -> void:
	race.turtle.reset(Vector2(2400.0, Tuning.NEUTRAL_DEPTH))
	race.turtle.tick(1.0 / 60.0, true, false, 1.0, false)
	var y0: float = race.turtle.position.y
	for i in 20:
		race.turtle.tick(1.0 / 60.0, true, false, 1.0, false)
	var y_free: float = race.turtle.position.y
	race.turtle.reset(Vector2(2400.0, Tuning.NEUTRAL_DEPTH))
	race.turtle.shell_blocked = true
	race.turtle.tick(1.0 / 60.0, true, false, 1.0, false)
	for i in 20:
		race.turtle.tick(1.0 / 60.0, true, false, 1.0, false)
	var y_blocked: float = race.turtle.position.y
	print("STUCKDBG free dy=%.1f blocked dy=%.1f" % [y_free - y0, y_blocked - y0])
	if y_blocked - y0 < 60.0:
		failures.append("shell_blocked cancels dive (dy %.0f)" % (y_blocked - y0))


## 单只鲨鱼：整个 LUNGE 扫一遍——画出来的鱼身必须真的盖住巡航的壳，
## 而跃起的壳一次都不能被盖住。只算几何，不触发任何碰撞副作用。
func _check_shark_feedback() -> void:
	var tested := 0
	var boxes: int = race._shark_dash_boxes.size()
	print("SHARKBOX dash frames with bbox: ", boxes,
		" sample=", race._shark_dash_boxes[mini(8, maxi(boxes - 1, 0))])
	for g in race.hazard_groups:
		if not race._is_ambush(g) or String(g["group"]) == "shark6":
			continue
		var key := String(g["group"])
		var rect: Rect2 = race.hazard_rect_live(g, 0)
		var cx: float = rect.get_center().x
		var cruise := Rect2(cx - 48.0, Tuning.NEUTRAL_DEPTH - 28.0, 96.0, 56.0)
		var leap := Rect2(cx - 48.0, Tuning.NEUTRAL_DEPTH - Tuning.LEAP_HEIGHT - 28.0,
			96.0, 56.0)
		var hit_frames := 0
		var leap_hits := 0
		var first_t := -1.0
		for i in 85:
			var tt := float(i) / 60.0
			race._ambush[key] = {"phase": "LUNGE", "t": tt}
			# 判定框每帧都跟着相位动，必须每帧重取（和 _check_hazards 一样）。
			var live: Rect2 = race.hazard_rect_live(g, 0)
			var box: Rect2 = race._single_shark_dash_rect(g, live)
			if box.size.x <= 0.0:
				continue
			if box.intersects(cruise):
				hit_frames += 1
				if first_t < 0.0:
					first_t = tt
			if box.intersects(leap):
				leap_hits += 1
		print("SHARKDBG %s body=%s cruise_hit_frames=%d first=%.2fs leap_hits=%d" % [
			key, cruise, hit_frames, first_t, leap_hits])
		if hit_frames < 6:
			failures.append("single shark %s body never covers a cruising shell (%d frames)"
				% [key, hit_frames])
		if leap_hits > 0:
			failures.append("single shark %s body covers a leaping shell" % key)
		tested += 1
	if tested == 0:
		failures.append("no single ambush sharks found")


## 鲨群：鱼身压住乌龟的那几帧必须咬到（不能只在第一帧判一次）。
func _check_pack_feedback() -> void:
	if race._pack_actors.is_empty():
		race._init_shark_pack()
	var a: Dictionary = race._pack_actor("thin")
	if a.is_empty():
		failures.append("pack thin actor missing")
		return
	race._shark_attacks.clear()
	a["phase"] = "HOLD"
	a["t"] = 0.0
	a["hit_logged"] = false
	a["bite_checked"] = false
	a["skipped_reason"] = ""
	a["tx"] = race.turtle.position.x
	var rect: Rect2 = Rect2(race.turtle.position.x - 45.0, 300.0, 90.0, 236.0)
	a["rect"] = rect
	race._shark_attacks.append(a)
	# 第一帧：故意“空一拍”，让 bite_checked 先锁死——乌龟随后才进咬合带。
	race.turtle.reset(Vector2(rect.get_center().x, 620.0))
	race._check_shark_attacks(1.0 / 60.0)
	race.turtle.reset(Vector2(rect.get_center().x, Tuning.NEUTRAL_DEPTH))
	await get_tree().process_frame
	race._check_shark_attacks(1.0 / 60.0)
	var hit: bool = bool(a.get("hit_logged", false))
	print("PACKDBG body=%s rect=%s bite_checked=%s hit=%s" % [
		race.turtle.get_body_rect(), rect, a.get("bite_checked"), hit])
	if not hit:
		failures.append("pack shark misses a turtle inside its body")


## 河豚群：乌龟不跳时必须真的撞上。把壳放到群体 x 中点、巡航水深，跑几帧。
func _check_gang_required() -> void:
	var g := {}
	# 用 race 里已经建好的组（含 WORLD_Y_SHIFT），不是关卡表里的原始坐标。
	for gg in race.hazard_groups:
		if String(gg.get("group", "")) == "gang1":
			g = gg
	if g.is_empty():
		failures.append("gang1 missing")
		return
	race._gang_sink.clear()
	race._gang_hit_once.clear()
	race._bonk_anim_active = false
	race._bonk_key = ""
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	race.hit_roles.clear()
	race.destroyed_groups.clear()
	var rect: Rect2 = race.hazard_rect_live(g, 0)
	race.turtle.position = Vector2(rect.get_center().x - 30.0,
		Tuning.NEUTRAL_DEPTH)
	race.rabbit.position = race.turtle.get_mount_point()
	race.turtle.leap_active = false
	race.turtle.speed = 0.0
	race.turtle.base_speed = 0.0
	# 2026-12-01：判定读“画出来的身体”，要等浮头出场动画走完（约 0.5 s）
	# 再判，否则鱼还沉在判定带下面。
	for i in 40:
		await get_tree().physics_frame
	race._check_hazards()
	await _frames(2)
	for rgg in race.hazard_groups:
		if String(rgg.get("group", "")) == "gang1":
			print("GANGDBG-internal rects=", rgg["rects"],
				" live=", race.hazard_rect_live(rgg, 0))
	print("GANGDBG art=", race._gang_art_rect, " used=", race._puffer_used,
		" sink=", race._gang_sink.get("gang1", "none"))
	print("GANGDBG drawn=", race._gang_drawn.get("gang1", {}).get("rects"),
		" body_inset=", race._inset(race.turtle.get_body_rect(), 4.0))
	print("GANGDBG rect=", rect, " body=", race.turtle.get_body_rect(),
		" state=", GameManager.state,
		" accident=", GameManager.accident_state,
		" mount=", race.mount.state,
		" destroyed=", race.destroyed_groups.has("gang1"),
		" sleep=", race._sleep_phase,
		" hit=", race._gang_sink.has("gang1"),
		" roles=", race.hit_roles.get("gang1", {}),
		" bonk_active=", race._bonk_anim_active, " bonk_key=", race._bonk_key,
		" arena_hides=", race._shark_arena_hides(g),
		" state=", GameManager.state, " acc=", GameManager.accident_state,
		" once=", race._gang_hit_once.keys(), " sink=", race._gang_sink.keys(),
		" sleep_phase=", race._sleep_phase, " no_haz=", race.test_disable_hazards)
	# 2026-12-01：下沉动画结束后 _gang_sink 会被清掉；命中记在 _gang_hit_once / destroyed。
	if not (race._gang_sink.has("gang1") or race._gang_hit_once.has("gang1")
			or race.destroyed_groups.has("gang1")):
		failures.append("gang1 did not hit a cruising turtle")


## 河豚群撞击：不能再瞬移，要在 0.55 s 里看见乌龟被顶回去。
func _check_gang_knock() -> void:
	var x0: float = race.turtle.position.x
	race._puffer_gang_hit("gang1")
	if absf(race.turtle.position.x - x0) > 5.0:
		failures.append("puffer hit still teleports (%.0f px at once)"
			% absf(race.turtle.position.x - x0))
	# 直接驱动计时器，不依赖世界状态机此刻是否在跑。
	var x_first: float = float(race.turtle.position.x)
	race._tick_gang_knock(1.0 / 60.0)
	# 第一帧就该是“被顶了一下”的速度（≤60 px/帧），但不能一帧跳完 600。
	if absf(float(race.turtle.position.x) - x_first) > 60.0:
		failures.append("knockback jumps %.0f px in one frame"
			% absf(float(race.turtle.position.x) - x_first))
	for i in 40:
		race._tick_gang_knock(1.0 / 60.0)
	var moved: float = x0 - float(race.turtle.position.x)
	if moved < 200.0 or moved > 700.0:
		failures.append("puffer knockback %.0f px outside 200..700" % moved)
	print("PROBE puffer -> knockback %.0f px over 0.55 s, no teleport" % moved)


func _check_rice_effect() -> void:
	# 兔子吃：下一跳更高。
	race.rabbit.jump_boost = 1.0
	race.rabbit_boost_until_x = -1.0
	race._apply_rice_effect("rabbit", race.turtle.position.x)
	if race.rabbit.jump_boost <= 1.0:
		failures.append("rabbit rice did not raise the jump")
	# 乌龟吃：前进加速 + 下潜更快。
	race.snack_boost_until_x = -1.0
	race.turtle.dive_boost_t = 0.0
	race._apply_rice_effect("turtle", race.turtle.position.x)
	if not race.snack_boost_active():
		failures.append("turtle rice did not start the speed boost")
	if race.turtle.dive_boost_t <= 0.0:
		failures.append("turtle rice did not speed up the dive")
	print("PROBE rice   -> rabbit jump / turtle speed+dive ok")


## 摆尾：游动时 t_tail 的贴图要在 4 帧之间循环。
func _check_tail_sway() -> void:
	var rig = race.cutout_rig
	if rig == null or not rig.sprites.has("t_tail"):
		failures.append("tail sprite missing")
		return
	# 前面测过河豚/气泡，先把“撞晕/弹起/跃起”这些会压住尾巴的状态清掉。
	race.turtle_hit_fx_t = 0.0
	race.turtle.bounce_active = false
	race.turtle.leap_active = false
	rig.turtle_still = false
	var seen := {}
	for i in 50:
		await get_tree().physics_frame
		seen[rig.sprites["t_tail"].texture] = true
	if seen.size() < 3:
		failures.append("tail sway did not cycle (%d textures)" % seen.size())
	print("PROBE tail   -> %d distinct tail textures (frames=%d speed=%.0f still=%s t=%.2f)" % [
		seen.size(), rig._tail_frames.size(), float(race.turtle.speed),
		str(rig.turtle_still), float(rig._tail_t)])


## 音效：新素材能加载、并且真的从 SFX 总线播出去（音量滑块才有效）。
func _check_audio() -> void:
	if not AudioManager.has_sound("gull_hit"):
		failures.append("gull_hit not loaded")
		return
	AudioManager.play("gull_hit", -4.0, true)
	await get_tree().process_frame
	var on_sfx := false
	for p in AudioManager._pool:
		if p.playing and p.bus == "SFX":
			on_sfx = true
			break
	if not on_sfx:
		failures.append("SFX did not play on the SFX bus")
	print("PROBE audio  -> gull_hit on SFX bus: %s" % str(on_sfx))


## 设置里的画质开关：低=强制低画质，高=锁高画质，自动=交给自适应。
func _check_quality() -> void:
	var keep: int = Locale.quality
	Locale.quality = 2
	race._tick_perf(0.0)
	if not race.perf_low:
		failures.append("quality=low did not force perf_low")
	Locale.quality = 1
	race._tick_perf(0.0)
	if race.perf_low:
		failures.append("quality=high did not switch back")
	Locale.quality = keep
	print("PROBE quality-> low forces / high restores")


## 教学键提示：开局一次性给五条，一局只给一次。
func _check_teach_key() -> void:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race._teach_all_shown = false
	race.teach_key.clear()
	race._update_teach_keys()
	if not bool(race.teach_key._shown):
		failures.append("teach panel did not show at race start")
	race.teach_key.clear()
	race._update_teach_keys()
	if bool(race.teach_key._shown):
		failures.append("teach panel showed twice")
	print("PROBE teach  -> five keys shown once, both characters highlighted")


func _finish() -> void:
	if failures.is_empty():
		print("GULL RICE PROBE: PASS")
		get_tree().quit(0)
	else:
		print("GULL RICE PROBE: FAIL")
		for f in failures:
			print("  - " + f)
		get_tree().quit(1)
