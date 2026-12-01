extends Node
## 开场分镜：连环画之后、教学之前。
## 直接加载真实的 race.tscn，用真实角色/码头/海面演，镜头从右往左平移。
## ESC / 左键跳过。

const LevelData = preload("res://scripts/systems/level_data.gd")
const RaceScene = preload("res://scenes/race.tscn")
const OverlayScript = preload("res://scripts/ui/intro_overlay.gd")

const T_OPEN := 0.90
const T_HOLD := 0.30
const T_PAN := 1.80
const T_SETTLE := 0.45
## 码头上的四句短对话；镜头停稳后再开始，最后一句“追上他”落点后起跳。
## 制作人 2026-11-25：加了两句台词，落地后不再空等 4.2 s；总长 15.3 → 12.5。
const T_TALK := 15.0
const T_WINDUP := 0.28
const T_TURTLE := 0.55
const T_WALK := 0.75
const T_RABBIT_WIND := 0.22
const T_RABBIT := 0.55
const T_BOB := 0.45
const T_HOLD_END := 0.35
const T_FADE := 0.45
const TOTAL := T_OPEN + T_HOLD + T_PAN + T_SETTLE + T_TALK + T_WINDUP + T_TURTLE 	+ T_WALK + T_RABBIT_WIND + T_RABBIT + T_BOB + T_HOLD_END + T_FADE
const START_X := 400.0
const SURFACE := 300.0
## 2026-11-26：木栈换成海滩后，角色站在沙滩平台上，不再高出水面 62 px。
## 6 px 是脚踩在沙面上的余量（沙面线由 race 对齐到 WATER_DRAW_Y）。
const DECK := SURFACE - 4.0

var race: Node
var overlay: Control
var t := 0.0
var done := false
var _landed := false
var _dust_done := false
var _turtle_sfx := false
var _rabbit_sfx := false
var _rabbit_land_sfx := false
var _wizard_sfx := false
var _capture := false
var _cap_idx := 0
var _cap_times := [0.35, 1.20, 2.40, 3.20, 4.00, 4.80, 5.60, 7.00]
## 取证：不读图，打印“兔子世界坐标 vs rig 实际画出的位置”，证明没有瞬移。
var _probe := false
var _probe_t := 0.0
var _turtle_foot_offset := 28.0
var _rabbit_foot_offset := 34.0
var _ground_aligned := false


var _cheer: AudioStreamPlayer


func _ready() -> void:
	# 2026-12-01：开场沿用连环画的同一首（intro 回退到 comic，不会重开）
	MusicManager.play("intro")
	# 欢呼声改到连环画开头播（声音先行）。
	process_mode = Node.PROCESS_MODE_ALWAYS
	_capture = OS.get_cmdline_user_args().has("--capture-intro")
	_probe = OS.get_cmdline_user_args().has("--probe-intro")
	race = RaceScene.instantiate()
	race.test_no_opening = true
	add_child(race)
	race.set_physics_process(false)
	race.opening_active = true
	race.test_no_finish = true
	race.test_disable_hazards = true
	race.test_no_lessons = true
	race.test_no_mischief = true
	race.test_no_showtime = true
	race.load_level(LevelData.groups(), [])
	# 2026-11-26（制作人）：开场画面上不要出现赛道障碍（之前 bird1 的海鸥
	# 一直画在右上角，因为开场只关了碰撞、没关绘制）。直接清空，只此一用。
	race.hazard_groups.clear()
	race.world_end = LevelData.WORLD_END
	if race._hud_layer != null:
		race._hud_layer.visible = false
	# 起点摆位：乌龟在码头尽头，兔子在左侧岸上
	race.turtle.reset(Vector2(START_X - 100.0, DECK - 28.0))
	race.turtle.base_speed = 0.0
	race.turtle.speed = 0.0
	# 码头段乌龟站定待机，不划水；跳出去以后再恢复游泳动画。
	if race.cutout_rig != null:
		race.cutout_rig.turtle_still = true
	race.rabbit.reset()
	# 站在码头上时不能用 RIDING：拆件 rig 把 RIDING 解释成“坐在壳上”，
	# 会让兔子先出现在乌龟壳上、再瞬移回码头起跳。IDLE 走真实世界坐标。
	race.rabbit.state = "IDLE"
	race.rabbit.position = Vector2(START_X - 240.0, DECK - 34.0)
	race.hide_dock_art = true
	race.hide_control_ring = true
	race.set_meta("intro_actor_ground", DECK)
	race.set_meta("intro_dock", true)
	race.camera.position = Vector2(START_X + 900.0, SURFACE)
	# 覆盖层必须放进 CanvasLayer：否则会吃到相机变换，黑缝/码头会错位。
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 50
	add_child(ui_layer)
	overlay = OverlayScript.new()
	overlay.race = race
	ui_layer.add_child(overlay)


func _align_dock_ground() -> void:
	if _ground_aligned or race == null:
		return
	# 制作人：不要再读 rig 的 contact_point（新拆件下会把兔子顶到天上）。
	_turtle_foot_offset = 42.0
	_rabbit_foot_offset = 50.0
	race.turtle.position.y = DECK - _turtle_foot_offset
	race.rabbit.position.y = DECK - _rabbit_foot_offset
	_ground_aligned = true


func _process(delta: float) -> void:
	if done:
		return
	# 加载 race 场景那一下会有大 delta；只丢掉这一下，不压缩正常帧的推进。
	# 之前 clamp 到 1/30 会让低帧率机器上的整段动画变慢，表现成“角色不跳”。
	var dt := delta
	if dt > 0.25:
		dt = 0.0
	t += dt
	_align_dock_ground()
	var open_p := clampf(t / T_OPEN, 0.0, 1.0)
	overlay.open_p = 1.0 - pow(1.0 - open_p, 3.0)
	overlay.t = t
	# 巫师：0.9 s 起从画面左缘外侧飞入，一直往右；镜头同时在往左移，
	# 所以他相对画面跑得很快——玩家看着他飞走，两兄弟还在原地聊。
	if t >= 0.9:
		# 2026-11-28（制作人）：巫师飞行音不要，起飞这一段保持安静。
		overlay.wizard_world_x = 430.0 + (t - 0.9) * 175.0
		overlay.wizard_world_y = 4.0 + sin(t * 2.2) * 6.0
		overlay.wizard_t = t - 0.9
	else:
		overlay.wizard_world_x = -1.0e9

	var pan_end := T_OPEN + T_HOLD + T_PAN
	var pan_p := clampf((t - (T_OPEN + T_HOLD)) / T_PAN, 0.0, 1.0)
	var e := pan_p * pan_p * (3.0 - 2.0 * pan_p)
	# 2026-11-26（制作人）：镜头停得比角色更靠右，角色落在画面左侧，
	# 沙滩图才能用接近 1:1 的尺寸整块盖满，左边不再缺一块。
	# 停位取 720：画面左缘 -80 落在“贴图左缘 -93”和“遮阳伞左缘 -60”之间——
	# 贴图边缘在画面外，伞完整可见。
	race.camera.position.x = lerpf(START_X + 900.0, START_X + 320.0, e)
	race.camera.position.y = SURFACE

	var settle := pan_end + T_SETTLE + T_TALK
	var wind_t0 := settle
	var turtle_t0 := wind_t0 + T_WINDUP
	var walk_t0 := turtle_t0 + T_TURTLE
	var rabbit_wind_t0 := walk_t0 + T_WALK
	var rabbit_t0 := rabbit_wind_t0 + T_RABBIT_WIND
	var bob_t0 := rabbit_t0 + T_RABBIT

	# 乌龟：先蹲一下蓄力，再跳（卡通式预备）。
	var turtle_x := START_X - 100.0
	var turtle_y := DECK - _turtle_foot_offset
	if t >= wind_t0 and t < turtle_t0:
		var p := clampf((t - wind_t0) / T_WINDUP, 0.0, 1.0)
		turtle_y += 12.0 * (p * p)
	elif t >= turtle_t0:
		if not _turtle_sfx:
			_turtle_sfx = true
			# 制作者 2026-11-25：起跳不出声，入水才是那一下水声。
		var p := clampf((t - turtle_t0) / T_TURTLE, 0.0, 1.0)
		var te := p * p * (3.0 - 2.0 * p)
		turtle_x = lerpf(START_X - 100.0, START_X + 35.0, te)
		turtle_y = lerpf(DECK - _turtle_foot_offset + 12.0,
			race.surface_ref() + 8.0,
			clampf(p * 1.35, 0.0, 1.0)) - sin(p * PI) * 100.0
		if not _dust_done:
			_dust_done = true
			race.turtle.position = Vector2(turtle_x, turtle_y)
			overlay.puffs.append({"pos": race.turtle.position + Vector2(0, 30),
				"age": 0.0, "kind": "dust_turtle"})
		if p >= 1.0 and not _landed:
			_landed = true
			AudioManager.play("turtle_dive", -9.0)
			race.set_meta("intro_splash", {"pos": race.turtle.position, "age": 0.0})
			overlay.puffs.append({"pos": Vector2(race.turtle.position.x, SURFACE),
				"age": 0.0, "kind": "splash"})
	# 2026-11-26（制作人）：对白期间只让**龟壳**上下动（整只乌龟不动）。
	# 偏移交给 cutout_rig 只作用在 t_shell 这一张图上，头/鳍/腿保持原位。
	var shell_bob := 0.0
	if overlay != null and overlay.has_method("talk_speaker"):
		var who_talk: String = String(overlay.talk_speaker())
		if who_talk != "":
			var talk_amp := 6.0 if who_talk == "shell" else (5.0 if who_talk == "rabbit" else 3.5)
			shell_bob = sin(t * 11.0) * talk_amp
	if race.cutout_rig != null:
		race.cutout_rig.shell_talk_y = shell_bob
	race.turtle.position = Vector2(turtle_x, turtle_y)
	race.turtle.state = "LEAPING" if t >= turtle_t0 and t < turtle_t0 + T_TURTLE 		else "CRUISING"

	# 兔子：从后面小碎步走到台边，停一下，再跳。
	var rabbit_x := START_X - 240.0
	var rabbit_y := DECK - _rabbit_foot_offset
	var rabbit_on_shell := false
	if t >= walk_t0 and t < rabbit_wind_t0:
		var p := clampf((t - walk_t0) / T_WALK, 0.0, 1.0)
		rabbit_x = lerpf(START_X - 240.0, START_X - 95.0, p)
		rabbit_y -= absf(sin(p * PI * 3.0)) * 9.0
		race.rabbit.state = "IDLE"
		if int(p * 3.0) != int((p - 0.02) * 3.0):
			race.rabbit.position = Vector2(rabbit_x, rabbit_y)
			overlay.puffs.append({"pos": Vector2(rabbit_x, rabbit_y + 19.0),
				"age": 0.0, "kind": "dust"})
	elif t >= rabbit_wind_t0 and t < rabbit_t0:
		var p := clampf((t - rabbit_wind_t0) / T_RABBIT_WIND, 0.0, 1.0)
		rabbit_x = START_X - 95.0
		rabbit_y += 10.0 * (p * p)
		race.rabbit.state = "CROUCHING"
	elif t >= rabbit_t0:
		if not _rabbit_sfx:
			_rabbit_sfx = true
			# 2026-11-28（制作人）：开场兔子跳上壳不需要起跳音——玩家没按任何键，
			# 和“乌龟起跳不出声”同一条规则，落地那一下才给反馈。
		var p := clampf((t - rabbit_t0) / T_RABBIT, 0.0, 1.0)
		var re := p * p * (3.0 - 2.0 * p)
		var mount: Vector2 = race.turtle.get_mount_point()
		rabbit_x = lerpf(START_X - 95.0, mount.x, re)
		rabbit_y = lerpf(DECK - _rabbit_foot_offset, mount.y - 6.0, re) - sin(p * PI) * 58.0
		race.rabbit.state = "JUMPING" if p < 1.0 else "RIDING"
		rabbit_on_shell = p >= 1.0
		if rabbit_on_shell and not _rabbit_land_sfx:
			_rabbit_land_sfx = true
			# 2026-11-29（制作人）：开场动画“乌龟接住兔子”也要用旧项目的 catch。
			AudioManager.play("catch", -5.0)
	race.rabbit.position = Vector2(rabbit_x, rabbit_y)

	# 两人上下晃一下
	if t >= bob_t0:
		var p := clampf((t - bob_t0) / T_BOB, 0.0, 1.0)
		var bob := -sin(p * PI) * 12.0
		race.turtle.position.y += bob
		if rabbit_on_shell:
			race.rabbit.position.y += bob
	# 关键：race 的物理被关掉了，必须手动重绘，否则角色停在第一帧。
	race.queue_redraw()
	if _probe:
		_probe_t += dt
		if _probe_t >= 0.10:
			_probe_t = 0.0
			var rigp := Vector2(-9999, -9999)
			if race.cutout_rig != null and race.cutout_rig.rabbit_root != null:
				rigp = race.cutout_rig.rabbit_root.global_position
			print("INTROPROBE t=%.2f st=%s rabbit=(%.1f,%.1f) rig=(%.1f,%.1f) turtle=(%.1f,%.1f) puffs=%d shadows=%s" % [
				t, String(race.rabbit.state), race.rabbit.position.x,
				race.rabbit.position.y, rigp.x, rigp.y,
				race.turtle.position.x, race.turtle.position.y,
				overlay.puffs.size(), str(race.shadow_log)])
	# 水花老化
	if race.has_meta("intro_splash"):
		var d: Dictionary = race.get_meta("intro_splash")
		d["age"] = float(d.get("age", 0.0)) + dt
	# 淡出
	var fade_start := TOTAL - T_FADE
	if t >= fade_start:
		overlay.fade = (t - fade_start) / T_FADE
	if _capture and _cap_idx < _cap_times.size() and t >= float(_cap_times[_cap_idx]):
		var dir := ProjectSettings.globalize_path("res://screenshots/ai_art_completion")
		DirAccess.make_dir_recursive_absolute(dir)
		get_viewport().get_texture().get_image().save_png(
			dir.path_join("intro_%02d.png" % _cap_idx))
		_cap_idx += 1
	if t >= TOTAL:
		_finish()


func _finish() -> void:
	if done:
		return
	done = true
	if race != null and race.cutout_rig != null:
		race.cutout_rig.turtle_still = false
	# 2026-11-26：结尾不许残留开场台词面板。
	if overlay != null and is_instance_valid(overlay):
		overlay.t = 999.0
	if _cheer != null and is_instance_valid(_cheer):
		_cheer.stop()
	GameManager.intro_played = true
	GameManager.save_story()
	if _capture:
		print("CAPTURE intro done")
		get_tree().quit(0)
		return
	if _probe:
		print("INTROPROBE DONE")
		get_tree().quit(0)
		return
	GameManager.start_tutorial()


func _input(_event: InputEvent) -> void:
	# 制作人：开场这段对话不允许跳过（很短，看完即可）。
	pass
