extends Control
## FEEL-15：氧气耗尽独立失败画面。不是普通结算，不写最佳纪录。

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const BrushOption = preload("res://scripts/ui/brush_option_button.gd")
## 制作人 2026-11-24 放进 sheet 的整张失败页插画（兔子落水、乌龟伸手）。
const FAIL_ART := preload("res://art_source/sheets/兔子落水失败页结算.jpg")

var _title: Label
var _sub: Label
var _button_row: HBoxContainer


var _brush_buttons: Array[Button] = []


func _ready() -> void:
	BrushOption.reset()
	MusicManager.play("fail")
	AudioManager.play("fail_sting", -3.0)
	queue_redraw()
	var args := OS.get_cmdline_user_args()
	# 截图用：允许指定失败原因/角色，不改变正式流程。
	for a in args:
		if a.begins_with("--fail-reason="):
			GameManager.failure_reason = a.get_slice("=", 1)
		elif a.begins_with("--fail-role="):
			GameManager.failure_role = a.get_slice("=", 1)
	_build()
	if "--capture-fail" in args:
		_capture_and_quit(_arg_after(args, "--capture-fail", "feel15-fail.png"))


func _draw() -> void:
	var view := get_viewport_rect().size
	# 制作人的整张失败页插画铺满（cover），不再用程序画的深水+气泡+龟壳。
	var art := Vector2(FAIL_ART.get_width(), FAIL_ART.get_height())
	var scale_k := maxf(view.x / art.x, view.y / art.y)
	var draw_size := art * scale_k
	draw_texture_rect(FAIL_ART,
		Rect2((view - draw_size) * 0.5, draw_size), false)
	# 中间压一层很淡的暗色，保证标题/按钮读得清，又不盖掉插画。
	draw_rect(Rect2(0.0, view.y * 0.30, view.x, view.y * 0.46),
		Color(0.015, 0.06, 0.10, 0.30))
	draw_rect(Rect2(0.0, 0.0, view.x, view.y * 0.12),
		Color(0.015, 0.06, 0.10, 0.22))
	draw_rect(Rect2(0.0, view.y * 0.88, view.x, view.y * 0.12),
		Color(0.015, 0.06, 0.10, 0.30))


func _build() -> void:
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	_title = Label.new()
	_title.text = Locale.t("fail.title")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 54)
	_title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.62))
	_title.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.10))
	_title.add_theme_constant_override("outline_size", 10)
	box.add_child(_title)
	_sub = Label.new()
	_sub.text = Locale.t("fail.sub_bonk"
		if GameManager.failure_reason == "BONK_OUT" else "fail.sub")
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.add_theme_font_size_override("font_size", 22)
	_sub.add_theme_color_override("font_color", Color(0.72, 0.9, 1.0))
	box.add_child(_sub)
	if GameManager.failure_reason == "BONK_OUT":
		var portrait = preload("res://scripts/ui/bro_portrait.gd").new()
		var role := GameManager.failure_role if GameManager.failure_role != "" else "turtle"
		portrait.role = role
		portrait.custom_minimum_size = Vector2(56, 56)
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(portrait)
		var quote := Label.new()
		quote.text = Locale.t("fail.line_bonk_turtle" if role == "turtle"
			else "fail.line_bonk")
		quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		quote.add_theme_font_size_override("font_size", 28)
		quote.add_theme_color_override("font_color", Color(1.0, 0.86, 0.62))
		box.add_child(quote)
	var reason := Label.new()
	if GameManager.failure_reason == "OXYGEN_OUT":
		reason.text = Locale.t("fail.reason_oxygen")
	elif GameManager.failure_reason == "BONK_OUT":
		reason.text = Locale.t("fail.reason_bonk")
	else:
		reason.text = GameManager.failure_reason
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reason.add_theme_font_size_override("font_size", 18)
	reason.add_theme_color_override("font_color", Color(1.0, 0.68, 0.48))
	box.add_child(reason)
	# 制作人要求：失败页不再给说教式 tip。
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	box.add_child(spacer)
	_button_row = HBoxContainer.new()
	_button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_button_row.add_theme_constant_override("separation", 40)
	box.add_child(_button_row)
	var again := _button(Locale.t("fail.again"),
		func() -> void: GameManager.start_race())
	_brush_buttons.append(again)
	var menu := _button(Locale.t("fail.menu"),
		func() -> void: GameManager.go_to_menu())
	_brush_buttons.append(menu)
	_button_row.add_child(again)
	_button_row.add_child(menu)
	# 2026-11-28（制作人）：和结算页统一——不再显示 R / M 快捷键提示，
	# 重开与返回只走上面的两个按钮。



## 和主菜单同一套：平时只有字，悬停/选中刷一道白色毛笔笔触。
func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	# 制作人 2026-11-24：白色笔触选中时文字改墨色，否则和笔触糊在一起看不见。
	# 用 meta 传，BrushOption.refresh 重新 apply 时不会被冲掉。
	BrushOption.apply(b, 30)
	b.pressed.connect(cb)
	return b


func _input(event: InputEvent) -> void:
	if not BrushOption.armed and (event is InputEventMouseMotion 			or event is InputEventKey or event is InputEventMouseButton):
		BrushOption.arm()
		for b in _brush_buttons:
			BrushOption.refresh(b)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	# R / M 由 GameManager 的全局输入处理；这里只补 ENTER。
	if event.physical_keycode == KEY_ENTER:
		GameManager.start_race()


func _capture_and_quit(file_name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png(
		dir.path_join(file_name))
	print("CAPTURE ", dir.path_join(file_name))
	get_tree().quit(0)


func _arg_after(args: PackedStringArray, flag: String, fallback: String) -> String:
	var i := args.find(flag)
	if i >= 0 and i + 1 < args.size() and not args[i + 1].begins_with("--"):
		return args[i + 1]
	return fallback
