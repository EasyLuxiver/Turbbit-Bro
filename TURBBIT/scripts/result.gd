extends Control
## 阶段 3 结算：显示完成时间、干净通过、连招、救援、失误、联合事故、S-D 等级
## 与个人纪录。§七-9 起固定数字总分不再出现在玩家界面，但仍在后台计算。
## 文字走 Locale；切换语言时立即刷新，不重开结算。

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const BrushOption = preload("res://scripts/ui/brush_option_button.gd")

var _title_label: Label
var _chase_label: Label
var _grade_label: Label
var _badge_panel: TextureRect
var _badge_tex: Dictionary = {}
var _total_label: Label
var _stats_label: Label
var _breakdown_grid: GridContainer
var _best_label: Label
var _try_label: Label
var _prompt_label: Label
var _cousin_line: Label
var _again_button: Button
var _menu_button: Button
var _bg_tex: Texture2D


func _ready() -> void:
	BrushOption.reset()
	MusicManager.play("result")
	AudioManager.play_or("result_sting", "", -3.0)
	_bg_tex = load("res://art_source/scene/generated/z1_islands_333333.png") as Texture2D
	queue_redraw()
	_build_ui()
	Locale.language_changed.connect(_on_language_changed)
	var args := OS.get_cmdline_user_args()
	if "--capture-result" in args:
		# 截图用样本数据；不调用 finalize_run，所以不会写 best.json。
		_fill_sample()
		for a in args:
			if a.begins_with("--grade="):
				GameManager.grade = a.substr(8)
				_refresh()
		# G17：-- --trynext 把样本改成“有连招、没亲手喂到”的那一局，
		# 拍「下次试试」这一行；只改内存里的样本值。
		if "--trynext" in args:
			GameManager.snack_switch_count = 0
			_refresh()
		_capture_and_quit(_arg_after(args, "--capture-result", "stage4_result.png"))


func _draw() -> void:
	var view := get_viewport_rect().size
	# 制作人 2026-11-23：结算不再程序画天/海/沙滩/旗子，直接用已有的海岛场景图。
	if _bg_tex != null:
		draw_texture_rect(_bg_tex, Rect2(Vector2.ZERO, view), false,
			Color(0.80, 0.85, 0.90, 1.0))
	else:
		draw_rect(Rect2(Vector2.ZERO, view), Color(0.55, 0.80, 0.95))
	# 文字底：一条上下渐隐的压暗带，不是纸面板。
	for i in 28:
		var k := float(i) / 27.0
		var a := 0.56 * sin(k * PI)
		draw_rect(Rect2(0, view.y * k, view.x, view.y / 27.0 + 1.0),
			Color(0.02, 0.07, 0.11, a))


func _draw_shell(p: Vector2, s: float) -> void:
	draw_circle(p, 30 * s, Color(0.2, 0.45, 0.2))
	draw_arc(p, 30 * s, 0, TAU, 24, Color(0.55, 0.85, 0.4), 3 * s)
	draw_arc(p, 19 * s, 0, TAU, 20, Color(0.55, 0.85, 0.4), 2 * s)
	draw_circle(p + Vector2(-9, -4) * s, 3.5 * s, Color(1, 1, 1))
	draw_circle(p + Vector2(9, -4) * s, 3.5 * s, Color(1, 1, 1))
	draw_circle(p + Vector2(-8, -4) * s, 1.8 * s, Color(0.08, 0.1, 0.1))
	draw_circle(p + Vector2(10, -4) * s, 1.8 * s, Color(0.08, 0.1, 0.1))
	draw_arc(p + Vector2(0, 2) * s, 10 * s, 0.25 * PI, 0.75 * PI, 8,
		Color(0.08, 0.12, 0.1), 2 * s)


func _label(size_px: int, color: Color, outline: int = 0) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.95))
		l.add_theme_constant_override("outline_size", outline)
	if Locale.heading_font != null and size_px >= 24:
		l.add_theme_font_override("font", Locale.heading_font)
	return l


func _build_ui() -> void:
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.anchor_top = 0.10
	center.offset_top = 0.0
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(900, 0)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(box)

	_title_label = _label(56, Color(1.0, 0.96, 0.84), 9)
	box.add_child(_title_label)

	_chase_label = _label(22, Color(0.94, 0.97, 1.0), 4)
	box.add_child(_chase_label)

	var grade_row := HBoxContainer.new()
	grade_row.alignment = BoxContainer.ALIGNMENT_CENTER
	grade_row.add_theme_constant_override("separation", 18)
	box.add_child(grade_row)
	_badge_panel = TextureRect.new()
	_badge_panel.custom_minimum_size = Vector2(84, 84)
	_badge_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_badge_panel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	grade_row.add_child(_badge_panel)
	for g in ["S", "A", "B", "C", "D"]:
		var medal_path := "res://art_source/ui/crops_v2/medal_%s.png" % g
		_badge_tex[g] = load(medal_path) as Texture2D
		if _badge_tex[g] == null:
			var img := Image.load_from_file(ProjectSettings.globalize_path(medal_path))
			if img != null:
				_badge_tex[g] = ImageTexture.create_from_image(img)
	var grade_texts := VBoxContainer.new()
	grade_texts.alignment = BoxContainer.ALIGNMENT_CENTER
	grade_texts.add_theme_constant_override("separation", 0)
	grade_row.add_child(grade_texts)
	var sync_label := _label(18, Color(0.94, 0.95, 0.90), 3)
	sync_label.text = Locale.t("result.sync")
	grade_texts.add_child(sync_label)
	_grade_label = _label(28, _grade_color(GameManager.grade), 5)
	_grade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	grade_texts.add_child(_grade_label)

	_total_label = _label(26, Color(1.0, 0.88, 0.52), 5)
	box.add_child(_total_label)
	_stats_label = _label(22, Color(0.96, 0.97, 0.96), 4)
	box.add_child(_stats_label)
	_best_label = _label(19, Color(1.0, 0.92, 0.72), 4)
	box.add_child(_best_label)
	_try_label = _label(22, Color(0.96, 0.97, 0.96), 4)
	box.add_child(_try_label)
	_prompt_label = _label(18, Color(0.90, 0.92, 0.90), 3)
	box.add_child(_prompt_label)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	box.add_child(row)
	_again_button = _button(row, Locale.t("result.again"),
		func() -> void: GameManager.start_race())
	_menu_button = _button(row, Locale.t("result.menu"),
		func() -> void: GameManager.go_to_menu())

	_refresh()


func _refresh() -> void:
	_title_label.text = Locale.t("result.title")
	_grade_label.text = Locale.grade_title(GameManager.grade)
	_grade_label.add_theme_color_override("font_color", _grade_color(GameManager.grade))
	if _badge_panel != null:
		var gg := String(GameManager.grade)
		if not _badge_tex.has(gg):
			gg = "D"
		_badge_panel.texture = _badge_tex.get(gg, null)
	_chase_label.text = Locale.t("result.chase_caught" if GameManager.caught_wizard else "result.chase_result")
	_total_label.text = Locale.t("result.total", ["%d" % GameManager.total_score])
	_stats_label.text = "   ".join(PackedStringArray([
		Locale.t("result.time", ["%6.2f" % GameManager.finish_time]),
		Locale.t("result.passes", ["%d" % GameManager.clean_pass_count]),
		Locale.t("result.mistakes", ["%d" % GameManager.accident_count]),
	]))
	var best_time := "--"
	if GameManager.best_time > 0.0:
		best_time = "%.2f" % GameManager.best_time
	var best_accidents := "--" if GameManager.best_accidents < 0 		else str(GameManager.best_accidents)
	var lines: Array[String] = [
		Locale.t("result.best", [best_time, best_accidents,
			GameManager.best_streak_record]),
	]
	if GameManager.new_best_time:
		lines.append(Locale.t("result.new_time"))
	if GameManager.new_best_streak:
		lines.append(Locale.t("result.new_streak"))
	_best_label.text = "   ".join(PackedStringArray(lines))
	if is_instance_valid(_try_label):
		_try_label.text = Locale.t("result.try_line")
		_try_label.visible = true
	_prompt_label.text = Locale.t("result.retry")
	if is_instance_valid(_again_button):
		_again_button.text = Locale.t("result.again")
	if is_instance_valid(_menu_button):
		_menu_button.text = Locale.t("result.menu")


func _refresh_breakdown() -> void:
	if _breakdown_grid == null:
		return
	for child in _breakdown_grid.get_children():
		child.free()
	_add_cell(Locale.t("result.table_item"), true)
	_add_cell(Locale.t("result.table_count"), true)
	_add_cell(Locale.t("result.table_points"), true)
	_add_cell(Locale.t("result.table_subtotal"), true)
	var counts := {}
	var sums := {}
	for e in GameManager.score_log:
		var cat := _score_category(String(e.get("reason", "")))
		if cat == "":
			continue
		counts[cat] = int(counts.get(cat, 0)) + 1
		sums[cat] = int(sums.get(cat, 0)) + int(e.get("points", 0))
	var order := ["clean", "precise", "bro_dive", "bro_ollie",
		"relay_perfect", "relay_clever", "snack_switch", "rescue_switch",
		"guard_precise", "showtime", "mistake", "joint"]
	var sum := 0
	for cat in order:
		var n := int(counts.get(cat, 0))
		if n <= 0:
			continue
		var pts := int(sums.get(cat, 0))
		sum += pts
		_add_cell(Locale.t("result.score_" + cat))
		_add_cell("%d" % n)
		_add_cell("%+d" % int(round(float(pts) / float(n))))
		_add_cell("%+d" % pts)
	if sum != GameManager.total_score:
		# add_score 有 0 分保底；把差额单独列出来，保证明细与总分对账。
		var diff := GameManager.total_score - sum
		_add_cell(Locale.t("result.score_floor"))
		_add_cell("-")
		_add_cell("-")
		_add_cell("%+d" % diff)
	_add_cell(Locale.t("result.table_total"), true)
	_add_cell("", true)
	_add_cell("", true)
	_add_cell("%d" % GameManager.total_score, true)


func _score_category(reason: String) -> String:
	if reason == "clean":
		return "clean"
	if reason.begins_with("precise:"):
		return "precise"
	if reason in ["bro_dive", "bro_ollie", "relay_perfect", "relay_clever",
			"snack_switch", "rescue_switch", "guard_precise", "showtime"]:
		return reason
	if reason.begins_with("mistake:"):
		return "mistake"
	if reason == "joint":
		return "joint"
	return ""


func _add_cell(text: String, header: bool = false) -> void:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(80, 0)
	l.add_theme_font_size_override("font_size", 19 if header else 18)
	l.add_theme_color_override("font_color",
		Color(1.0, 0.88, 0.55) if header else Color(0.95, 0.96, 0.95))
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.09, 0.92))
	l.add_theme_constant_override("outline_size", 3)
	_breakdown_grid.add_child(l)


func _on_language_changed(_code: String) -> void:
	_refresh()


func _button(box: Container, text: String, cb: Callable) -> Button:
	# 和主菜单同一套：平时只有字，悬停/选中刷一道白色毛笔笔触。
	var button := Button.new()
	button.text = text
	BrushOption.apply(button, 30)
	button.pressed.connect(cb)
	box.add_child(button)
	return button


func _input(event: InputEvent) -> void:
	if not BrushOption.armed and (event is InputEventMouseMotion 			or event is InputEventKey or event is InputEventMouseButton):
		BrushOption.arm()
		for b in [_again_button, _menu_button]:
			BrushOption.refresh(b)


func _focus_again() -> void:
	if is_instance_valid(_again_button) and _again_button.is_inside_tree():
		_again_button.grab_focus()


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


func _draw_tubo(p: Vector2, s: float) -> void:
	var body := Color(0.95, 0.95, 0.93)
	draw_circle(p, 24 * s, body)
	draw_rect(Rect2(p + Vector2(-13, -62) * s, Vector2(9, 38) * s), body)
	draw_rect(Rect2(p + Vector2(4, -62) * s, Vector2(9, 38) * s), body)
	draw_circle(p + Vector2(10, -4) * s, 3 * s, Color(0.1, 0.1, 0.1))


