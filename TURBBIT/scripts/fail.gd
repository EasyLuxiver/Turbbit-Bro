extends Control
## FEEL-15：氧气耗尽独立失败画面。不是普通结算，不写最佳纪录。

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

var _title: Label
var _sub: Label
var _button_row: HBoxContainer
var _fail_rig: Node2D
var _shell_tex: Texture2D


func _ready() -> void:
	MusicManager.play("fail")
	AudioManager.play_or("fail_sting", "", -3.0)
	queue_redraw()
	var args := OS.get_cmdline_user_args()
	# 截图用：允许指定失败原因/角色，不改变正式流程。
	for a in args:
		if a.begins_with("--fail-reason="):
			GameManager.failure_reason = a.get_slice("=", 1)
		elif a.begins_with("--fail-role="):
			GameManager.failure_role = a.get_slice("=", 1)
	# 失败页顶部的 BITT 壳用拆件原图，不用两个绿圆占位。
	var shell_path := "res://art_source/turtle/龟壳.png"
	_shell_tex = load(shell_path) as Texture2D
	if _shell_tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(shell_path))
		if img != null:
			_shell_tex = ImageTexture.create_from_image(img)
	_build()
	_build_fail_rig()
	if "--capture-fail" in args:
		_capture_and_quit(_arg_after(args, "--capture-fail", "feel15-fail.png"))


func _draw() -> void:
	var view := get_viewport_rect().size
	# 深水 + 气泡：失败是“水下”的，不是普通结算的沙滩。
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.035, 0.13, 0.20))
	draw_rect(Rect2(0, view.y * 0.22, view.x, view.y * 0.78),
		Color(0.02, 0.16, 0.24))
	for i in 18:
		var x := fmod(float(i) * 137.0 + 40.0, view.x)
		var y := fmod(float(i) * 83.0 + 120.0, view.y)
		draw_circle(Vector2(x, y), 3.0 + float(i % 4),
			Color(0.5, 0.9, 1.0, 0.22))
	# 上方够不着的 BITT 龟壳：用正式拆件，保持和主游戏同族。
	if _shell_tex != null:
		var sw := 300.0
		var sh := sw * float(_shell_tex.get_height()) / float(_shell_tex.get_width())
		draw_texture_rect(_shell_tex,
			Rect2(view.x * 0.80, view.y * 0.10, sw, sh), false,
			Color(1, 1, 1, 0.80))
		# 壳和兔子之间的气泡：读作“在水下，够不到”。
		for i in 5:
			var bx := view.x * (0.52 + 0.05 * i)
			var by := view.y * (0.56 - 0.05 * i)
			draw_circle(Vector2(bx, by), 3.0 + float(i % 3),
				Color(0.55, 0.90, 1.0, 0.30))


func _build_fail_rig() -> void:
	var view := get_viewport_rect().size
	var c := Vector2(view.x * 0.20, view.y * 0.80)
	_fail_rig = preload("res://scenes/cutout_rig.tscn").instantiate()
	_fail_rig.show_turtle = GameManager.failure_role == "turtle"
	_fail_rig.show_rabbit = GameManager.failure_role != "turtle"
	_fail_rig.position = c - Vector2(330.0, 470.0) * 0.40
	add_child(_fail_rig)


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
	_button_row.add_theme_constant_override("separation", 20)
	box.add_child(_button_row)
	var again := _button(Locale.t("fail.again"),
		func() -> void: GameManager.start_race())
	var menu := _button(Locale.t("fail.menu"),
		func() -> void: GameManager.go_to_menu())
	_button_row.add_child(again)
	_button_row.add_child(menu)
	var hint := Label.new()
	hint.text = Locale.t("fail.hint")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color(0.6, 0.78, 0.9))
	box.add_child(hint)
	get_tree().process_frame.connect(func() -> void: again.grab_focus(), CONNECT_ONE_SHOT)


## 和主菜单同一套：平时只有字，悬停/选中才出现紫色框。
func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if Locale.heading_font != null:
		b.add_theme_font_override("font", Locale.heading_font)
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.84))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.96, 0.84))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.90, 0.60))
	b.add_theme_color_override("font_outline_color", Color(0.03, 0.08, 0.12, 0.95))
	b.add_theme_constant_override("outline_size", 6)
	var empty := StyleBoxEmpty.new()
	var hot := StyleBoxFlat.new()
	hot.bg_color = Color(0.46, 0.17, 0.72, 0.90)
	hot.border_color = Color(1.0, 0.93, 0.70, 0.95)
	hot.set_border_width_all(2)
	hot.set_corner_radius_all(7)
	hot.content_margin_left = 20
	hot.content_margin_right = 20
	for st in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, empty)
	b.add_theme_stylebox_override("hover", hot)
	b.add_theme_stylebox_override("focus", hot)
	b.pressed.connect(cb)
	return b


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
