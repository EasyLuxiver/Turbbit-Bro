extends Control
## 结算页：海岛背景 + 设置页同款奶油面板 + 龟壳头像台词。
## 数字总分继续后台计算；文字走 Locale，切语言立即刷新。

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const BrushOption = preload("res://scripts/ui/brush_option_button.gd")
const PANEL_BASE := preload("res://assets/menu/settings/base.png")
const CLOUD0 := preload("res://assets/menu/settings/cloud0.png")
const CLOUD1 := preload("res://assets/menu/settings/cloud1.png")
const CLOUD2 := preload("res://assets/menu/settings/cloud2.png")
const SHELL_AVATAR := preload("res://art_source/ui/avatars_1124/avatar_rabbit.png")

const INK := Color(0.22, 0.14, 0.08)
const MUTED := Color(0.44, 0.35, 0.26)
const GOLD := Color(0.62, 0.38, 0.10)

var _title_label: Label
var _chase_label: Label
var _grade_label: Label
var _badge: Control
var _total_label: Label
var _stats_label: Label
var _best_label: Label
var _try_label: Label
## 2026-11-29（制作人）：追到魔法师时，旁边放他的序列帧动画。
var _wizard_frames: Array[Texture2D] = []
var _wizard_rect: TextureRect
var _story_label: Label
var _time_label: Label
var _wizard_glow: Control
var _wizard_fly := false
var _wiz_t := 0.0
var _prompt_label: Label
var _again_button: Button
var _menu_button: Button
var _bg_tex: Texture2D


func _process(delta: float) -> void:
	if _wizard_rect == null or not _wizard_rect.visible or _wizard_frames.is_empty():
		return
	_wiz_t += delta
	_wizard_rect.texture = _wizard_frames[int(_wiz_t * 8.0) % _wizard_frames.size()]
	if _wizard_fly:
		# 没追到：他往右飞走并淡出。
		_wizard_rect.position.x += 120.0 * delta
		_wizard_rect.modulate.a = maxf(_wizard_rect.modulate.a - 0.55 * delta, 0.0)
		if _wizard_rect.modulate.a <= 0.01:
			_wizard_rect.visible = false


func _draw_wizard_glow() -> void:
	var c := _wizard_glow.size * 0.5
	for i in 4:
		var r := 26.0 + float(i) * 12.0
		draw_circle(c, r, Color(0.66, 0.42, 1.0, 0.10 - float(i) * 0.02))


func _ready() -> void:
	BrushOption.reset()
	MusicManager.play("result")
	_bg_tex = load("res://art_source/scene/generated/z1_islands_333333.png") as Texture2D
	queue_redraw()
	_build_ui()
	Locale.language_changed.connect(_on_language_changed)
	# 2026-11-29（制作人）：从黑场淡入，别一下子全出来。
	var veil := ColorRect.new()
	veil.color = Color(0.02, 0.03, 0.05, 1.0)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tw := create_tween()
	tw.tween_property(veil, "color:a", 0.0, 0.55).set_ease(Tween.EASE_OUT)
	tw.tween_callback(veil.queue_free)
	var args := OS.get_cmdline_user_args()
	if "--capture-result" in args:
		_fill_sample()
		for a in args:
			if a.begins_with("--grade="):
				GameManager.grade = a.substr(8)
				_refresh()
		if "--trynext" in args:
			GameManager.snack_switch_count = 0
			_refresh()
		_capture_and_quit(_arg_after(args, "--capture-result", "stage4_result.png"))


func _draw() -> void:
	var view := get_viewport_rect().size
	# 背景：真的小岛图，按 cover 铺满，不拉伸。
	if _bg_tex != null:
		var tw := float(_bg_tex.get_width())
		var th := float(_bg_tex.get_height())
		var k := maxf(view.x / tw, view.y / th)
		draw_texture_rect(_bg_tex,
			Rect2((view - Vector2(tw, th) * k) * 0.5, Vector2(tw, th) * k), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, view), Color(0.55, 0.80, 0.95))
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.02, 0.06, 0.10, 0.28))
	# 与设置页同一套：云在面板后面，奶油面板压在上面。
	var sc := view.x / 1920.0
	draw_texture_rect(CLOUD2, Rect2(Vector2(61, 59) * sc,
		Vector2(953, 424) * sc), false)
	draw_texture_rect(CLOUD0, Rect2(Vector2(782, 404) * sc,
		Vector2(1034, 356) * sc), false)
	draw_texture_rect(CLOUD1, Rect2(Vector2(366, 632) * sc,
		Vector2(414, 199) * sc), false)
	draw_texture_rect(PANEL_BASE,
		Rect2(Vector2(187, 25) * sc, Vector2(1546, 1036) * sc), false)


func _label(size_px: int, color: Color, outline: int = 0) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(1, 0.98, 0.92, 0.9))
		l.add_theme_constant_override("outline_size", outline)
	if Locale.heading_font != null and size_px >= 24:
		l.add_theme_font_override("font", Locale.heading_font)
	return l


func _build_ui() -> void:
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 9)
	box.custom_minimum_size = Vector2(820, 0)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(box)

	_title_label = _label(52, INK)
	box.add_child(_title_label)

	# 龟壳说话：头像 + 台词，不再用“（龟壳）：”前缀。
	var chase_row := HBoxContainer.new()
	chase_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chase_row.add_theme_constant_override("separation", 10)
	box.add_child(chase_row)
	var avatar := TextureRect.new()
	avatar.texture = SHELL_AVATAR
	avatar.custom_minimum_size = Vector2(46, 46)
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chase_row.add_child(avatar)
	_chase_label = _label(24, INK)
	_chase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	chase_row.add_child(_chase_label)
	_wizard_rect = TextureRect.new()
	_wizard_rect.custom_minimum_size = Vector2(120, 120)
	_wizard_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wizard_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_wizard_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wizard_rect.visible = false
	chase_row.add_child(_wizard_rect)
	# 2026-11-29（制作人）：魔法师后面加一层很淡的紫色辉光（纯绘制，不加素材）。
	_wizard_glow = Control.new()
	_wizard_glow.custom_minimum_size = Vector2(150, 150)
	_wizard_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wizard_glow.draw.connect(_draw_wizard_glow)
	_wizard_glow.visible = false
	chase_row.add_child(_wizard_glow)
	# 序列帧：制作人给的 wiz_00..05。
	for wi in 6:
		var wp := "res://assets/art/wizard/wiz_%02d.png" % wi
		var wt: Texture2D = null
		if ResourceLoader.exists(wp):
			wt = load(wp) as Texture2D
		if wt == null:
			var wimg := Image.load_from_file(ProjectSettings.globalize_path(wp))
			if wimg != null:
				wt = ImageTexture.create_from_image(wimg)
		if wt != null:
			_wizard_frames.append(wt)

	var grade_row := HBoxContainer.new()
	grade_row.alignment = BoxContainer.ALIGNMENT_CENTER
	grade_row.add_theme_constant_override("separation", 12)
	box.add_child(grade_row)
	_badge = Control.new()
	_badge.custom_minimum_size = Vector2(84, 84)
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_badge.draw.connect(_draw_badge)
	grade_row.add_child(_badge)
	var grade_texts := VBoxContainer.new()
	grade_texts.alignment = BoxContainer.ALIGNMENT_CENTER
	grade_texts.add_theme_constant_override("separation", 0)
	grade_row.add_child(grade_texts)
	# 制作人 2026-11-24：评级放上面，默契度在下面，整块居中。
	_grade_label = _label(26, INK)
	_grade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	grade_texts.add_child(_grade_label)
	var sync_label := _label(16, MUTED)
	sync_label.text = Locale.t("result.sync")
	sync_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	grade_texts.add_child(sync_label)

	_total_label = _label(34, GOLD)
	box.add_child(_total_label)
	_stats_label = _label(20, INK)
	box.add_child(_stats_label)
	_best_label = _label(17, MUTED)
	box.add_child(_best_label)
	_story_label = _label(20, INK)
	_story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_label.custom_minimum_size = Vector2(640, 0)
	_story_label.add_theme_constant_override("line_spacing", 6)
	_story_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story_label.visible = false
	box.add_child(_story_label)
	_time_label = _label(22, INK)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_time_label)
	_try_label = _label(20, INK)
	box.add_child(_try_label)
	# 2026-11-28（制作人）：结算页不要“R 再来一次 · M 返回”这行字，
	# 也不再用 R/M 快捷键——重开/返回只走下面两个按钮。
	_prompt_label = _label(16, MUTED)
	_prompt_label.visible = false
	box.add_child(_prompt_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	box.add_child(spacer)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 34)
	box.add_child(row)
	_again_button = _button(row, Locale.t("result.again"),
		func() -> void: GameManager.start_race())
	_menu_button = _button(row, Locale.t("result.menu"),
		func() -> void: GameManager.go_to_menu())

	_refresh()


## 徽章：奶油圆牌 + 按等级上色的环 + 等级字（原来的 medal 裁图边缘被切）。
func _draw_badge() -> void:
	if _badge == null:
		return
	var c := Vector2(42, 42)
	var grade := String(GameManager.grade)
	var col := _grade_color(grade)
	_badge.draw_circle(c, 37, Color(0.97, 0.92, 0.78))
	_badge.draw_circle(c, 33, Color(0.90, 0.82, 0.62))
	_badge.draw_arc(c, 36, 0.0, TAU, 48, col, 4.0)
	_badge.draw_arc(c, 30, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 1.5)
	var f: Font = Locale.heading_font if Locale.heading_font != null \
		else ThemeDB.fallback_font
	_badge.draw_string(f, Vector2(4, 56), grade,
		HORIZONTAL_ALIGNMENT_CENTER, 76, 38, col.darkened(0.25))


func _refresh() -> void:
	_title_label.text = Locale.t("result.title")
	_grade_label.text = Locale.grade_title(GameManager.grade)
	_grade_label.add_theme_color_override("font_color", INK)
	if _badge != null:
		_badge.queue_redraw()
	var tsec := int(GameManager.finish_time)
	var time_line := Locale.t("result.time_line", [str(tsec / 60), str(tsec % 60)])
	_chase_label.text = Locale.t("result.chase_caught" if GameManager.caught_wizard
		else "result.chase_result")
	if _story_label != null:
		_story_label.visible = GameManager.caught_wizard
		_story_label.text = Locale.t("result.catch_story") if GameManager.caught_wizard else ""
	if _wizard_glow != null:
		_wizard_glow.visible = GameManager.caught_wizard and not _wizard_frames.is_empty()
	if _wizard_rect != null:
		_wizard_rect.visible = not _wizard_frames.is_empty()
		# 没追到：魔法师往右飞走（位移 + 淡出），不换图。
		if not GameManager.caught_wizard and _wizard_rect.visible:
			_wizard_fly = true
		if _wizard_rect.visible:
			_wizard_rect.texture = _wizard_frames[0]
	_total_label.text = Locale.t("result.total", ["%d" % GameManager.total_score])
	if _time_label != null:
		var ts := int(GameManager.finish_time)
		_time_label.text = Locale.t("result.time_line", [str(ts / 60), str(ts % 60)])
	_stats_label.text = "   ".join(PackedStringArray([
		Locale.t("result.time", ["%6.2f" % GameManager.finish_time]),
		Locale.t("result.passes", ["%d" % GameManager.clean_pass_count]),
		Locale.t("result.mistakes", ["%d" % GameManager.accident_count]),
	]))
	var best_time := "--"
	if GameManager.best_time > 0.0:
		best_time = "%.2f" % GameManager.best_time
	var best_accidents := "--" if GameManager.best_accidents < 0 \
		else str(GameManager.best_accidents)
	var lines: Array[String] = [
		Locale.t("result.best", [best_time, best_accidents,
			GameManager.best_streak_record]),
	]
	if GameManager.new_best_time:
		lines.append(Locale.t("result.new_time"))
	if GameManager.new_best_streak:
		lines.append(Locale.t("result.new_streak"))
	_best_label.text = "   ".join(PackedStringArray(lines))
	# 追到了就不再提示“少点失误就能追上他”（台词会自相矛盾）。
	if is_instance_valid(_try_label):
		_try_label.text = Locale.t("result.try_line")
		_try_label.visible = not GameManager.caught_wizard
	_prompt_label.text = ""
	if is_instance_valid(_again_button):
		_again_button.text = Locale.t("result.again")
	if is_instance_valid(_menu_button):
		_menu_button.text = Locale.t("result.menu")


func _on_language_changed(_code: String) -> void:
	_refresh()


func _button(box: Container, text: String, cb: Callable) -> Button:
	var button := Button.new()
	button.text = text
	# 奶油面板上：墨色字 + 金色笔触。用 meta 传给 BrushOption，
	# 这样鼠标一动触发 refresh 重新 apply 时，金色笔触和墨色字都不会被冲回白色。
	button.set_meta("brush_modulate", Color(1.0, 0.90, 0.58, 0.95))
	BrushOption.apply(button, 30)
	button.pressed.connect(cb)
	box.add_child(button)
	return button


func _input(event: InputEvent) -> void:
	if not BrushOption.armed and (event is InputEventMouseMotion \
			or event is InputEventKey or event is InputEventMouseButton):
		BrushOption.arm()
		for b in [_again_button, _menu_button]:
			BrushOption.refresh(b)


func _fill_sample() -> void:
	GameManager.caught_wizard = true
	GameManager.grade = "S"
	GameManager.total_score = 9500
	GameManager.score_log.clear()
	for i in 44:
		GameManager.score_log.append({"reason": "clean", "points": 100})
	for i in 3:
		GameManager.score_log.append({"reason": "bro_ollie", "points": 300})
	for i in 8:
		GameManager.score_log.append({"reason": "bro_dive", "points": 250})
	for i in 22:
		GameManager.score_log.append({"reason": "relay_perfect", "points": 100})
	GameManager.finish_time = 296.63
	GameManager.rabbit_casualties = 0
	GameManager.turtle_failures = 0
	GameManager.perfect_cooperation = 54
	GameManager.showtime_count = 18
	GameManager.best_streak = 54
	GameManager.accident_count = 0
	GameManager.clean_pass_count = 55
	GameManager.combo_dive_count = 8
	GameManager.combo_ollie_count = 3
	GameManager.rescue_success_count = 4
	GameManager.snack_switch_count = 3
	GameManager.joint_accident_count = 0
	_refresh()


func _arg_after(args: PackedStringArray, flag: String, fallback: String) -> String:
	var i := args.find(flag)
	if i >= 0 and i + 1 < args.size() and not args[i + 1].begins_with("--"):
		return args[i + 1]
	return fallback


func _capture_and_quit(file_name: String) -> void:
	# 等入场黑场淡完再拍。
	await get_tree().create_timer(0.8).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join(file_name)
	get_viewport().get_texture().get_image().save_png(path)
	print("CAPTURE ", path)
	get_tree().quit(0)


func _grade_color(grade: String) -> Color:
	match grade:
		"S":
			return Color(0.86, 0.55, 0.10)
		"A":
			return Color(0.24, 0.54, 0.26)
		"B":
			return Color(0.20, 0.45, 0.66)
		"C":
			return Color(0.70, 0.40, 0.15)
		_:
			return Color(0.65, 0.20, 0.15)
