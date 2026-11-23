extends Control
## 阶段 3 结算：显示完成时间、干净通过、连招、救援、失误、联合事故、S-D 等级
## 与个人纪录。§七-9 起固定数字总分不再出现在玩家界面，但仍在后台计算。
## 文字走 Locale；切换语言时立即刷新，不重开结算。

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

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


func _ready() -> void:
	MusicManager.play("result")
	AudioManager.play_or("result_sting", "", -3.0)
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
	# FEEL-15：终点是明亮完整的海岸终点，不再是黑暗空场。
	for i in 12:
		var k := float(i) / 11.0
		draw_rect(Rect2(0, view.y * k / 3.0, view.x, view.y / 3.0 + 2.0),
			Color(0.42 + 0.18 * k, 0.72 + 0.12 * k, 0.88 + 0.06 * k))
	draw_rect(Rect2(0, view.y * 0.46, view.x, view.y * 0.20),
		Color(0.06, 0.42, 0.52))
	draw_rect(Rect2(0, view.y * 0.66, view.x, view.y * 0.34),
		Color(0.78, 0.66, 0.40))
	draw_circle(Vector2(view.x * 0.82, view.y * 0.14), 92.0,
		Color(1.0, 0.86, 0.35, 0.92))
	draw_circle(Vector2(view.x * 0.82, view.y * 0.14), 116.0,
		Color(1.0, 0.90, 0.50, 0.20))
	# 终点舞台：木板 + 彩旗，读作“到达终点”，不是结算表格背景。
	draw_rect(Rect2(view.x * 0.06, view.y * 0.66, view.x * 0.88, 18),
		Color(0.52, 0.35, 0.18))
	for i in 9:
		var x := view.x * (0.08 + 0.10 * i)
		draw_line(Vector2(x, view.y * 0.66), Vector2(x, view.y * 0.60),
			Color(0.34, 0.22, 0.12), 4)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, view.y * 0.60), Vector2(x + 34, view.y * 0.615),
			Vector2(x, view.y * 0.635)]),
			Color(1.0, 0.45 + 0.2 * (i % 2), 0.3, 0.85))
	# 文字底：一条上下渐隐的压暗带，不是纸面板；保证文字压在海面/沙滩上也读得清。
	for i in 28:
		var k := float(i) / 27.0
		var a := 0.34 * sin(k * PI)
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


func _build_ui() -> void:
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 制作人 2026-11-23：结算不再是一张纸，文字直接落在终点海面上。
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 5)
	box.custom_minimum_size = Vector2(840, 0)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(box)

	_title_label = Label.new()
	_title_label.text = Locale.t("result.title")
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 38)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	# 背景的太阳圆会压在标题后面，加描边保证两种语言都读得清。
	_title_label.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.02, 0.95))
	_title_label.add_theme_constant_override("outline_size", 8)
	if Locale.heading_font != null:
		_title_label.add_theme_font_override("font", Locale.heading_font)
	box.add_child(_title_label)

	_chase_label = Label.new()
	_chase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chase_label.add_theme_font_size_override("font_size", 18)
	_chase_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	_chase_label.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.09, 0.92))
	_chase_label.add_theme_constant_override("outline_size", 4)
	box.add_child(_chase_label)

	# S/A/B/C/D 徽章：圆形纸牌 + 粗棕描边 + 等级色，和奶油 UI 同族。
	var grade_row := HBoxContainer.new()
	grade_row.alignment = BoxContainer.ALIGNMENT_CENTER
	grade_row.add_theme_constant_override("separation", 18)
	box.add_child(grade_row)
	_badge_panel = TextureRect.new()
	_badge_panel.custom_minimum_size = Vector2(68, 68)
	_badge_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_badge_panel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	grade_row.add_child(_badge_panel)
	# 制作人 UI 参考图里裁出的 S/A/B/C/D 奖章。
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
	var sync_label := Label.new()
	sync_label.text = Locale.t("result.sync")
	sync_label.add_theme_font_size_override("font_size", 18)
	sync_label.add_theme_color_override("font_color", Color(0.94, 0.94, 0.88))
	sync_label.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.09, 0.92))
	sync_label.add_theme_constant_override("outline_size", 4)
	grade_texts.add_child(sync_label)
	_grade_label = Label.new()
	_grade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_grade_label.add_theme_font_size_override("font_size", 24)
	_grade_label.add_theme_color_override("font_color", _grade_color(GameManager.grade))
	_grade_label.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.09, 0.95))
	_grade_label.add_theme_constant_override("outline_size", 5)
	grade_texts.add_child(_grade_label)

	_total_label = Label.new()
	_total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_total_label.add_theme_font_size_override("font_size", 20)
	_total_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52))
	_total_label.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 0.95))
	_total_label.add_theme_constant_override("outline_size", 5)
	box.add_child(_total_label)

	_cousin_line = Label.new()
	_cousin_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cousin_line.add_theme_font_size_override("font_size", 18)
	_cousin_line.add_theme_color_override("font_color", Color(1.0, 0.93, 0.78))
	_cousin_line.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.95))
	_cousin_line.add_theme_constant_override("outline_size", 4)
	box.add_child(_cousin_line)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	box.add_child(spacer)

	# 中间明细放进固定高度的滚动区：条目多时只滚这里，
	# 底部“再玩一次/返回主菜单”永远留在面板内。
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 260)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	box.add_child(scroll)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 4)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(mid)

	_stats_label = Label.new()
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.add_theme_font_size_override("font_size", 18)
	_stats_label.add_theme_color_override("font_color", Color(0.96, 0.97, 0.96))
	_stats_label.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.09, 0.92))
	_stats_label.add_theme_constant_override("outline_size", 4)
	mid.add_child(_stats_label)

	_breakdown_grid = GridContainer.new()
	_breakdown_grid.name = "ScoreBreakdown"
	_breakdown_grid.columns = 4
	_breakdown_grid.add_theme_constant_override("h_separation", 22)
	_breakdown_grid.add_theme_constant_override("v_separation", 2)
	_breakdown_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mid.add_child(_breakdown_grid)

	_best_label = Label.new()
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_best_label.add_theme_font_size_override("font_size", 18)
	_best_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	_best_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.95))
	_best_label.add_theme_constant_override("outline_size", 4)
	_best_label.add_theme_color_override("font_outline_color", Color(0.96, 0.90, 0.78, 0.95))
	_best_label.add_theme_constant_override("outline_size", 4)
	mid.add_child(_best_label)

	# G17：一条「下次试试」。只显示 Local 里选中的那一句；没有建议时整行隐藏。
	_try_label = Label.new()
	_try_label.name = "TryNext"
	_try_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_try_label.add_theme_font_size_override("font_size", 18)
	_try_label.add_theme_color_override("font_color", Color(0.80, 1.0, 0.80))
	_try_label.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.04, 0.92))
	_try_label.add_theme_constant_override("outline_size", 4)
	_try_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mid.add_child(_try_label)

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 8)
	box.add_child(spacer2)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 18)
	_prompt_label.add_theme_color_override("font_color", Color(0.96, 0.97, 0.96))
	_prompt_label.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.09, 0.92))
	_prompt_label.add_theme_constant_override("outline_size", 4)
	_prompt_label.add_theme_color_override("font_outline_color", Color(0.96, 0.90, 0.78, 0.95))
	_prompt_label.add_theme_constant_override("outline_size", 5)
	box.add_child(_prompt_label)

	# 真正可点的结算按钮：再玩一次 / 返回主菜单。R / M 仍是快捷键。
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	_again_button = _button(row, Locale.t("result.again"),
		func() -> void: GameManager.start_race())
	_menu_button = _button(row, Locale.t("result.menu"),
		func() -> void: GameManager.go_to_menu())
	for b in [_again_button, _menu_button]:
		b.custom_minimum_size = Vector2(300, 46)
		b.add_theme_font_size_override("font_size", 21)

	_refresh()
	get_tree().process_frame.connect(_focus_again, CONNECT_ONE_SHOT)


func _refresh() -> void:
	_title_label.text = Locale.t("result.title")
	var gc := _grade_color(GameManager.grade)
	_grade_label.add_theme_color_override("font_color", gc)
	_grade_label.text = Locale.grade_title(GameManager.grade)
	if _badge_panel != null:
		var gg := String(GameManager.grade)
		if not _badge_tex.has(gg):
			gg = "D"
		_badge_panel.texture = _badge_tex.get(gg, null)
	if _chase_label != null:
		_chase_label.text = Locale.t("result.chase_result")
	var g := String(GameManager.grade)
	if g not in ["S", "A", "B", "C", "D"]:
		g = "D"
	if _cousin_line != null:
		_cousin_line.text = Locale.t("result.cousin_" + g)
	# 顶部只放本局结果；逐项得分在下面的明细表里，不再重复“干净通过”。
	_total_label.text = Locale.t("result.total", ["%d" % GameManager.total_score])
	_stats_label.text = "      ".join([
		Locale.t("result.time", ["%6.2f" % GameManager.finish_time]),
		Locale.t("result.passes", ["%d" % GameManager.clean_pass_count]),
		Locale.t("result.mistakes", ["%d" % GameManager.accident_count]),
	])
	_refresh_breakdown()
	var best_time := "--"
	if GameManager.best_time > 0.0:
		best_time = "%.2f s" % GameManager.best_time
	var best_accidents := "--" if GameManager.best_accidents < 0 \
		else str(GameManager.best_accidents)
	var lines := [
		Locale.t("result.best", [best_time, best_accidents,
			GameManager.best_streak_record]),
	]
	if GameManager.new_best_time:
		lines.append(Locale.t("result.new_time"))
	if GameManager.new_best_streak:
		lines.append(Locale.t("result.new_streak"))
	_best_label.text = "   ".join(PackedStringArray(lines))
	if is_instance_valid(_try_label):
		var try_key := GameManager.next_try_key()
		var goal := ""
		if g != "S":
			if GameManager.accident_count > 0:
				goal = Locale.t("result.next_goal_clean",
					["%d" % GameManager.accident_count])
			elif GameManager.total_score < 8000:
				goal = Locale.t("result.next_goal_score")
		var parts: Array[String] = []
		if try_key != "":
			parts.append(Locale.t(try_key))
		if goal != "":
			parts.append(goal)
		_try_label.visible = not parts.is_empty()
		_try_label.text = "   ".join(PackedStringArray(parts))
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
	# 和主菜单同一套：平时只有字，悬停/选中才出现紫色框。
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if Locale.heading_font != null:
		button.add_theme_font_override("font", Locale.heading_font)
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.84))
	button.add_theme_color_override("font_focus_color", Color(1.0, 0.96, 0.84))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.90, 0.60))
	button.add_theme_color_override("font_outline_color", Color(0.10, 0.06, 0.03, 0.95))
	button.add_theme_constant_override("outline_size", 6)
	var empty := StyleBoxEmpty.new()
	var hot := StyleBoxFlat.new()
	hot.bg_color = Color(0.46, 0.17, 0.72, 0.90)
	hot.border_color = Color(1.0, 0.93, 0.70, 0.95)
	hot.set_border_width_all(2)
	hot.set_corner_radius_all(7)
	hot.content_margin_left = 20
	hot.content_margin_right = 20
	for st in ["normal", "pressed", "disabled"]:
		button.add_theme_stylebox_override(st, empty)
	button.add_theme_stylebox_override("hover", hot)
	button.add_theme_stylebox_override("focus", hot)
	button.pressed.connect(cb)
	box.add_child(button)
	return button


func _focus_again() -> void:
	if is_instance_valid(_again_button) and _again_button.is_inside_tree():
		_again_button.grab_focus()


func _fill_sample() -> void:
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


