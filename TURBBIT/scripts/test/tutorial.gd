extends Node
## FEEL-11 P1：60–90 秒教学，接在 7 格连环画之后、正式 55 组之前。
##
## 4 步：TUBO 跳/趴 → SHIFT 到 BITT 跃/潜 → 第一次电流接力 → 自己过组合。
## 大表哥只在教学/开场/区域转换/结尾出现；这里不写 best.json。
## 完成或按 K 跳过后进入正式比赛（GameManager.start_race）。

const LevelData = preload("res://scripts/systems/level_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const Tuning = preload("res://scripts/systems/tuning.gd")
const BroPortraitScript = preload("res://scripts/ui/bro_portrait.gd")

const SPEED := 220.0
## 教学直接跑正式 Z1：前几组障碍就是教学素材，不另建/不删除关卡。
const END_X := 6800.0
const STEP_X := [1900.0, 3600.0, 6000.0, 6800.0]

var race: Node
var step := 0
var _t := 0.0
var _finished := false
var _handoff_t := -1.0
var _black_t := 0.0
var _fade_rect: ColorRect
var _jumped := false
var _crouched := false
var _leaped := false
var _dived := false
var _relay_seen := false
var _accidents0 := 0
var _fail_t := 0.0
var _qa_t := 0.0
var _armed_dialog := false
var _line_full := ""
var _line_t := 0.0
var _qa_wait := false
var _title: Label
var _line: Label
var _hint: Label
var _fail: Label
var _step_label: Label
var _rabbit_p: Control
var _turtle_p: Control
var _panel: PanelContainer
var _skip_button: Button
var _panel_node: Control
var _overlay: CanvasLayer


func _ready() -> void:
	# 2026-12-01（制作人）：教学就在正赛里，不要再切曲子——否则正赛 BGM
	# 刚起就被换掉，听感是“放了一下又停”。
	if GameManager.intro_played and not OS.get_cmdline_user_args().has("--capture"):
		_fade_in_from_black()
	GameManager.test_no_best = true
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.current_control = "rabbit"
	race = load("res://scenes/race.tscn").instantiate()
	add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	race.opening_active = false
	race.test_no_finish = true
	race.test_no_coop_hint = true
	race.test_no_lessons = true
	# 制作人 2026-11-25：失控条从开局就涨，教学对话期间也不例外。
	race.test_no_mischief = false
	race.test_no_showtime = true
	# 教学也使用统一弹开；否则高墙/礁石会变成“按住”而不是可读的碰撞反馈。
	race.test_no_bounce = false
	race.world_end = END_X
	race.turtle.reset(Vector2(400.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	# 正式 Z1 全量载入；教学只是覆盖层，不再自建/删除障碍。
	race.load_level(LevelData.groups(), [])
	race.world_end = END_X
	race.turtle.base_speed = SPEED
	race.turtle.speed = SPEED
	race.rabbit.attach(race.turtle.get_mount_point())
	_accidents0 = GameManager.accident_count
	_build_overlay()
	_set_step(0)
	# 制作人 2026-11-25：不要一上来就弹台词，等接近第一只海鸟再出现。
	if _panel != null:
		_panel.visible = false
	if "--capture" in OS.get_cmdline_user_args():
		_capture.call_deferred()


func _process(delta: float) -> void:
	if _skip_button != null and is_instance_valid(_skip_button):
		# 制作人 2026-11-22：K 跳过固定到屏幕右上角（HUD 计时卡下方），
		# 不再贴着对话框，也不再随语言/分辨率钻进文字列。
		var vp := get_viewport().get_visible_rect().size
		# 贴着屏幕上方的教学对话面板：用面板实际矩形算，贴紧右侧。
		var target := Vector2(vp.x - 190.0, 26.0)
		if _panel_node != null and is_instance_valid(_panel_node):
			target = _panel_node.position 				+ Vector2(_panel_node.size.x + 8.0, 4.0)
		target.x = minf(target.x, vp.x - 178.0)
		_skip_button.position = target
		_skip_button.size = Vector2(170, 44)
	if _handoff_t > 0.0:
		_handoff_t -= delta
		if _handoff_t <= 0.0:
			_continue_to_race()
		return
	if _finished or race == null:
		return
	_t += delta
	if not _armed_dialog and race != null and race.turtle != null:
		var hz: Dictionary = race.next_hazard_info()
		if not hz.is_empty() and float(hz.get("distance", 1.0e9)) < 560.0:
			_armed_dialog = true
			if _panel != null and is_instance_valid(_panel):
				_panel.visible = true
	if _line_full != "" and _line != null and is_instance_valid(_line):
		_line_t += delta
		var n := int(_line_t * 22.0)
		_line.text = _line_full.substr(0, mini(n, _line_full.length()))
	if _qa_wait and step == 3 and _line != null and is_instance_valid(_line):
		_qa_t += delta
		if _qa_t >= 1.0:
			_qa_wait = false
			_line_full = Locale.t("tutorial.step4_a")
			_line_t = 0.0
			_set_speaker("rabbit")
			# 答话换人：行弹一下，读作“龟壳开口了”。
			_line.pivot_offset = _line.size * 0.5
			_line.scale = Vector2(1.06, 1.06)
			var tw := create_tween()
			tw.tween_property(_line, "scale", Vector2.ONE, 0.16) 				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if _fail_t > 0.0:
		_fail_t -= delta
		if _fail_t <= 0.0 and _fail != null:
			_fail.visible = false
	# 实际动作采样：不要求玩家按对每一步才推进；错过也会在 x 阈值处继续。
	if race.rabbit.state in ["JUMPING", "FALLING"]:
		_jumped = true
	if race.rabbit.state == "CROUCHING":
		_crouched = true
	if race.turtle.leap_active:
		_leaped = true
	if race.turtle.diving:
		_dived = true
	for row in race.relay_log:
		if String(row.get("result", "")) in ["clever", "perfect"]:
			_relay_seen = true
	_refresh_hint()
	if GameManager.accident_count > _accidents0:
		_accidents0 = GameManager.accident_count
		_show_fail()
	var x: float = race.turtle.position.x
	# 不管前面哪一步漏了，到教学终点必须收尾，不能因为 step<3 一直不结束。
	if x >= END_X - 80.0:
		_finish()
		return
	if step < 3:
		var gate := false
		match step:
			0: gate = _jumped and _crouched
			1: gate = _leaped and _dived
			2: gate = _relay_seen
		if x >= STEP_X[step] and gate:
			_set_step(step + 1)
		elif x >= STEP_X[step] + 900.0:
			# 没做到也放行，但明确告诉玩家漏了哪一步；不把教学变成卡关。
			_show_fail()
			_set_step(step + 1)
	elif x >= END_X - 80.0:
		_finish()


func _set_step(s: int) -> void:
	step = s
	if _line == null:
		return
	GameManager.prompt.emit("")
	GameManager.hint.emit("")
	_step_label.text = ""
	_step_label.visible = false
	_title.text = ""
	_title.visible = false
	# 三格提示的最后一格（第三拍）用红色 + 轻微震动；前两格保持中性。
	var danger := s == 2
	_line.add_theme_color_override("font_color",
		Color(0.78, 0.12, 0.08) if danger else Color(0.22, 0.14, 0.08))
	_line_full = ""
	_line_t = 0.0
	_line.text = ""
	_set_speaker("turtle")
	_hint.visible = true
	_hint.add_theme_color_override("font_color",
		Color(0.72, 0.10, 0.08) if danger else Color(0.18, 0.38, 0.36))
	if danger:
		AudioManager.play("hit_soft_01", -9.0)
		_shake_panel()
	match s:
		0:
			_line_full = Locale.t("tutorial.step1")
			_hint.text = Locale.t("tutorial.step1_hint")
		1:
			_line_full = Locale.t("tutorial.step2")
			_hint.text = Locale.t("tutorial.step2_hint")
		2:
			_line_full = Locale.t("tutorial.step3")
			_hint.text = Locale.t("tutorial.step3_hint")
		_:
			# 制作人 2026-11-24：一问一答，先乌龟后（壳里的）兔子。
			_line_full = Locale.t("tutorial.step4_q")
			# 2026-11-28（制作人）：最后一步不要留一行空的提示——直接收起。
			_hint.text = ""
			_hint.visible = false
			_qa_t = 0.0
			_qa_wait = true


func _shake_panel() -> void:
	if _panel == null or not is_instance_valid(_panel):
		return
	# 对话框在 x=430；旧值 390 会让第三拍震完永久左移 40 px。
	var base := Vector2(430, 18)
	var tw := create_tween()
	tw.tween_property(_panel, "position", base + Vector2(6, 0), 0.04)
	tw.tween_property(_panel, "position", base + Vector2(-5, 0), 0.04)
	tw.tween_property(_panel, "position", base + Vector2(3, 0), 0.04)
	tw.tween_property(_panel, "position", base, 0.06)


## 大表哥的提示必须跟着“现在控的是谁”走；否则玩家已经在 BITT 上，
## 底栏还在教 TUBO 的键。
## 谁说话就显示谁的头像（龟壳=乌龟，回答=兔子）。
func _set_speaker(who: String) -> void:
	if _rabbit_p != null:
		_rabbit_p.visible = who == "rabbit"
	if _turtle_p != null:
		_turtle_p.visible = who == "turtle"


func _refresh_hint() -> void:
	if _hint == null:
		return
	var on_turtle := GameManager.current_control == "turtle"
	match step:
		0:
			_hint.text = Locale.t("tutorial.step1_hint_on_turtle" if on_turtle
				else "tutorial.step1_hint")
		1:
			_hint.text = Locale.t("tutorial.step2_hint")
		2:
			_hint.text = Locale.t("tutorial.step3_hint")


func _show_fail() -> void:
	if _fail == null:
		return
	_fail.text = Locale.t("tutorial.fail")
	# 制作人 2026-11-24：这条提示直接不要了，不再显示。
	_fail.visible = false
	if true:
		return
	# 制作人 2026-11-24：失败提示改红字 + 轻晃（幅度很小）。
	_fail.add_theme_color_override("font_color", Color(0.80, 0.14, 0.10))
	_fail.visible = true
	_fail_t = 2.2
	var base := _fail.position
	var tw := create_tween()
	for i in 4:
		tw.tween_property(_fail, "position", base + Vector2(2.0 if i % 2 == 0 else -2.0, 0), 0.06)
	tw.tween_property(_fail, "position", base, 0.06)


func _fade_in_from_black() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 200
	add_child(layer)
	var rect := ColorRect.new()
	rect.color = Color(0.02, 0.045, 0.07, 1.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	var tw := create_tween()
	tw.tween_property(rect, "color:a", 0.0, 0.38)
	tw.tween_callback(layer.queue_free)


func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 35
	add_child(_overlay)
	var panel := PanelContainer.new()
	# FEEL-13 P1-B：1920 下左上 HUD 实际到 x≈332（逻辑 1600 基准），
	# 原来 280 会把「SHIFT 当前控制」压掉；右移到 HUD 之后。
	panel.position = Vector2(430, 6)
	_panel_node = panel
	panel.custom_minimum_size = Vector2(640, 0)
	_panel = panel
	# 制作人：对话框半透明，不遮住前方第一个海鸟。
	# 2026-11-22：对话框改成和左上角 HUD 当前角色卡同族的奶油卡 + 金边，
	# 不再用带木角的 ComfyUI 对话框。
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(1.0, 0.96, 0.86, 0.94)
	fsb.border_color = Color(1.0, 0.76, 0.22)
	fsb.set_border_width_all(4)
	fsb.set_corner_radius_all(16)
	fsb.shadow_color = Color(1.0, 0.78, 0.28, 0.50)
	fsb.shadow_size = 8
	fsb.shadow_offset = Vector2.ZERO
	fsb.content_margin_left = 44
	fsb.content_margin_right = 44
	fsb.content_margin_top = 20
	fsb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", fsb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	# 制作人 2026-11-24：龟壳说话只留兔子头像，并用括号括起来，不再叠龟壳头像。
	var portraits := HBoxContainer.new()
	portraits.add_theme_constant_override("separation", 1)
	portraits.custom_minimum_size = Vector2(64, 48)
	var paren_l := UiTheme.make_label("(", 30, Color(0.40, 0.30, 0.18))
	paren_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portraits.add_child(paren_l)
	# 2026-12-01（制作人）：两个人对话要换头像——兔子 / 乌龟各一个，谁说话显示谁。
	_rabbit_p = BroPortraitScript.new()
	_rabbit_p.role = "rabbit"
	_rabbit_p.custom_minimum_size = Vector2(42, 42)
	_rabbit_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portraits.add_child(_rabbit_p)
	_turtle_p = BroPortraitScript.new()
	_turtle_p.role = "turtle"
	_turtle_p.custom_minimum_size = Vector2(42, 42)
	_turtle_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_turtle_p.visible = false
	portraits.add_child(_turtle_p)
	var paren_r := UiTheme.make_label(")", 30, Color(0.40, 0.30, 0.18))
	paren_r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portraits.add_child(paren_r)
	row.add_child(portraits)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	# FEEL-29：文本列宽度固定，不随提示文字长短变化。
	# 否则 SHIFT 换人后提示变长，同一列里的主台词会重新换行。
	box.custom_minimum_size = Vector2(500, 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	_title = UiTheme.make_label("", 22, Color(0.58, 0.32, 0.08))
	if Locale.heading_font != null:
		_title.add_theme_font_override("font", Locale.heading_font)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0))
	box.add_child(_title)
	_line = UiTheme.make_label("", 20, Color(0.22, 0.14, 0.08))
	if Locale.heading_font != null:
		_line.add_theme_font_override("font", Locale.heading_font)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0))
	box.add_child(_line)
	_hint = UiTheme.make_label("", 16, Color(0.18, 0.38, 0.36))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# FEEL-29：提示换人后会变长；允许换行，避免把整列撑宽、带偏主台词。
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0))
	box.add_child(_hint)
	_fail = UiTheme.make_label("", 16, Color(1.0, 0.55, 0.4))
	_fail.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_fail.visible = false
	# 制作人 2026-11-24：失败提示垫一层纸底，别和龟壳/场景糊在一起。
	var fail_sb := StyleBoxFlat.new()
	fail_sb.bg_color = Color(0.985, 0.965, 0.91, 0.92)
	fail_sb.border_color = Color(0.18, 0.14, 0.10, 0.85)
	fail_sb.set_border_width_all(1)
	fail_sb.content_margin_left = 8
	fail_sb.content_margin_right = 8
	fail_sb.content_margin_top = 2
	fail_sb.content_margin_bottom = 2
	_fail.add_theme_stylebox_override("normal", fail_sb)
	box.add_child(_fail)
	_step_label = UiTheme.make_label("", 14, Color(0.62, 0.78, 0.86))
	_step_label.visible = false
	_step_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_step_label)
	# 制作人 2026-11-22：K 跳过只要文字，不要纸键帽/底板。
	_skip_button = Button.new()
	_skip_button.text = Locale.t("intro.skip")
	_skip_button.flat = true
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		_skip_button.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_skip_button.add_theme_font_size_override("font_size", 24)
	if Locale.heading_font != null:
		_skip_button.add_theme_font_override("font", Locale.heading_font)
	_skip_button.add_theme_color_override("font_color", Color(1, 0.96, 0.82))
	_skip_button.add_theme_color_override("font_hover_color", Color(1, 0.82, 0.42))
	_skip_button.add_theme_color_override("font_pressed_color", Color(1, 0.70, 0.28))
	_skip_button.add_theme_color_override("font_outline_color", Color(0.02, 0.012, 0.006, 0.98))
	_skip_button.add_theme_constant_override("outline_size", 5)
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip_button.position = Vector2(1414, 112)
	_skip_button.size = Vector2(170, 50)
	_skip_button.pressed.connect(_finish)
	_overlay.add_child(_skip_button)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.visible = false
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(_fade_rect)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_K or event.keycode == KEY_K:
		_finish()
		get_viewport().set_input_as_handled()


func _continue_to_race() -> void:
	# 开场分镜已经放在教学之前（菜单 → intro → 教学）；这里不再插第二段。
	_resume_race_now()


func _resume_race_now() -> void:
	# 制作人 2026-11-22：教学不算正式一局。时间、分数、事故、连招/
	# 救援/喂食计数全部从交接点重新开始；已经跑过的赛道进度保留。
	GameManager.race_time = 0.0
	GameManager.accident_count = 0
	GameManager.total_score = 0
	GameManager.score_log.clear()
	GameManager.clean_pass_count = 0
	GameManager.perfect_cooperation = 0
	GameManager.perfect_streak = 0
	GameManager.best_streak = 0
	GameManager.combo_dive_count = 0
	GameManager.combo_ollie_count = 0
	GameManager.snack_switch_count = 0
	GameManager.rescue_success_count = 0
	GameManager.joint_accident_count = 0
	GameManager.rabbit_casualties = 0
	GameManager.turtle_failures = 0
	GameManager.waterlogged = 0
	GameManager.waterlogged_t = 0.0
	GameManager.bro_meter = 0
	GameManager.accident_state = "NONE"
	GameManager.combo = 0
	GameManager.set_oxygen(Tuning.OXYGEN_MAX)
	GameManager.oxygen_phase = "SAFE"
	GameManager.pickup_window = false
	race.turtle.refill_stamina()
	# 制作人质检：教学结束不再重载 race，也不把兔子和乌龟归位；
	# 只收掉教学 UI、恢复正赛参数，从当前位置接着跑。
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
		_overlay = null
	GameManager.tutorial_done = true
	GameManager.test_no_best = false
	GameManager.state = GameManager.GameState.RUNNING
	Engine.time_scale = 1.0
	GameManager.race_fade_in = false
	race.test_no_finish = false
	race.test_no_coop_hint = false
	race.test_no_lessons = false
	race.test_no_mischief = false
	race.test_no_showtime = false
	race.test_no_bounce = false
	race.opening_active = false
	race.world_end = LevelData.WORLD_END
	# 关卡从一开始就是正式 Z1，全量 53 组；这里只恢复系统，不 load_level。
	race.turtle.speed = float(race.current_zone.get("base_speed", SPEED))
	race.turtle.base_speed = float(race.current_zone.get("base_speed", SPEED))
	var near: Dictionary = race.next_hazard_info()
	print("TUTORIAL CONTINUE x=%.0f next=%.0f" % [
		race.turtle.position.x, float(near.get("distance", -1.0))])


func _finish() -> void:
	if _finished:
		return
	_finished = true
	GameManager.tutorial_done = true
	GameManager.save_story()
	print("TUTORIAL DONE x=%.0f t=%.1f step=%d" % [
		race.turtle.position.x, _t, step])
	# FEEL-22：不画假终点，也不跨线瞬移回起点。
	# 先让大表哥说完，再进入正式训练。
	GameManager.prompt.emit("")
	GameManager.hint.emit("")
	# 2026-11-29（制作人）：教学收尾，把玩家推向“去追魔法师”。
	GameManager.bro_say.emit("shell", Locale.t("tutorial.close"))
	_line.text = ""
	_hint.text = ""
	_step_label.text = ""
	# 2026-12-01（制作人）：教学结束后不要留一个空对话框。
	if _panel != null:
		_panel.visible = false
	_hint.visible = false
	_fail.visible = false
	_set_speaker("")
	_step_label.visible = false
	# 用 _process 计时，headless/手动步进也能稳定走完过渡。
	_handoff_t = 1.4


## 龟壳里的 BITT：只画形状，不引入素材。壳里有眼睛和一点魔法光。
class ShellPortrait:
	extends Control
	var _tex: Texture2D

	func _ready() -> void:
		_tex = _load_shell()

	func _load_shell() -> Texture2D:
		var path := "res://art_source/ui/avatars_1124/avatar_turtle.png"
		var tex := load(path) as Texture2D
		if tex != null:
			return tex
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		return ImageTexture.create_from_image(img) if img != null else null

	func _draw() -> void:
		if _tex != null:
			var tw := float(_tex.get_width())
			var th := float(_tex.get_height())
			var s := minf(size.x / tw, (size.y - 8.0) / th)
			var w := tw * s
			var h := th * s
			draw_texture_rect(_tex, Rect2((size.x - w) * 0.5,
				(size.y - h) * 0.5 + 2.0, w, h), false)
			return
		var c := size * 0.5
		var shell := Color(0.2, 0.45, 0.2)
		var rim := Color(0.55, 0.85, 0.4)
		var line := Color(0.1, 0.25, 0.12)
		draw_circle(c + Vector2(0, 8), 38, shell)
		draw_arc(c + Vector2(0, 8), 38, 0, TAU, 28, rim, 3)
		draw_arc(c + Vector2(0, 8), 24, 0, TAU, 24, rim, 2)
		for i in 4:
			var a := i * PI * 0.5 + 0.3
			draw_line(c + Vector2(0, 8), c + Vector2(cos(a), sin(a)) * 30 + Vector2(0, 8),
				line, 2)
		draw_circle(c + Vector2(-12, 4), 4.5, Color(1, 1, 1))
		draw_circle(c + Vector2(12, 4), 4.5, Color(1, 1, 1))
		draw_circle(c + Vector2(-11, 4), 2.2, Color(0.08, 0.1, 0.1))
		draw_circle(c + Vector2(13, 4), 2.2, Color(0.08, 0.1, 0.1))
		draw_arc(c + Vector2(0, 10), 13, 0.25 * PI, 0.75 * PI, 10, line, 2)
		draw_arc(c, 46, PI * 0.15, PI * 0.85, 16, Color(0.65, 0.95, 1.0, 0.55), 2)


func _capture() -> void:
	await get_tree().create_timer(1.0).timeout
	var dir := ProjectSettings.globalize_path("res://docs/reports/longrun/feel11")
	DirAccess.make_dir_recursive_absolute(dir)
	if _panel != null:
		_panel.visible = true
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(
		dir.path_join("tutorial-step1.png"))
	print("CAPTURE step1 rabbit=", _rabbit_p.visible, " turtle=", _turtle_p.visible,
		" title='", _title.text, "' title_visible=", _title.visible)
	_set_step(2)
	await get_tree().create_timer(0.4).timeout
	get_viewport().get_texture().get_image().save_png(
		dir.path_join("tutorial-step3.png"))
	# 2026-12-01（制作人）：一问一答要换头像——问答走同一条流程，这里等答话切人。
	_set_step(3)
	_qa_t = 0.0
	_qa_wait = true
	await get_tree().create_timer(1.5).timeout
	get_viewport().get_texture().get_image().save_png(
		dir.path_join("tutorial-step4.png"))
	print("CAPTURE step4 rabbit=", _rabbit_p.visible, " turtle=", _turtle_p.visible,
		" line='", _line.text, "'")
	# 收尾态：对话框必须整个收起，不能留空框。
	_finish()
	await get_tree().process_frame
	print("CAPTURE finish panel_visible=", _panel.visible if _panel != null else "null",
		" rabbit=", _rabbit_p.visible, " turtle=", _turtle_p.visible)
	print("CAPTURE tutorial")
	get_tree().quit(0)
