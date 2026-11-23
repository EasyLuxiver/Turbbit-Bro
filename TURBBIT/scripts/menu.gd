extends Control
## 主菜单专项（2026-11-21）：
## 中央是“兔子举着乌龟、身上沾着史莱姆药水”的场景，中央偏下是纯文字菜单。
## 不使用矩形按钮/面板作为主菜单；设置/退出确认沿用已有纸面子页。

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SlimeScript = preload("res://scripts/ui/menu_slime.gd")
const RaceScript = preload("res://scripts/race.gd")

const OPT_UNSEL := Color(1.0, 0.96, 0.88)
const OPT_SEL := Color(1.0, 0.82, 0.42)
const OPT_DARK := Color(0.16, 0.09, 0.05)

var _settings_open := false
var _quit_confirm_open := false
var _root: Control
var _focusables: Array[Button] = []
var _focus_index := 0
var _starting := false
var _race_warm_done := false

var _t := 0.0
var _bg_tex: Texture2D
var _logo_tex: Texture2D
var _rig: Node2D
var _badge: TextureRect
var _badge_base := Vector2(660.0, 215.0)
var _slime: Control
var _selected: Button
var _rig_base := Vector2(602.0, 188.0)
var _rig_scale := Vector2(1.50, 1.50)


func _ready() -> void:
	MusicManager.play("menu")
	queue_redraw()
	Locale.language_changed.connect(_on_language_changed)
	_bg_tex = _tex("res://art_source/scene/generated/z1_islands_333333.png")
	# 角色场景：现有拆件 rig（透明），代码摆位；只做轻量 sway/Q 弹。
	_rig = preload("res://scenes/cutout_rig.tscn").instantiate()
	_rig.race = null
	_rig.show_turtle = true
	_rig.show_rabbit = true
	_rig.position = _rig_base
	_rig.scale = _rig_scale
	add_child(_rig)
	# 制作人 2026-11-22：先用原拆件角色，不用 UI参考图2 的卡面。
	_rig.visible = true
	_slime = SlimeScript.new()
	_slime.center = Vector2(800.0, 380.0)
	_slime.scale_mul = 1.0
	add_child(_slime)
	var args := OS.get_cmdline_user_args()
	if "--settings" in args or "--capture-settings" in args:
		_settings_open = true
	_refresh()
	if not ("--capture-menu" in args or "--capture-settings" in args \
			or "--capture-menu-dynamics" in args or "--menu-soak" in args):
		_fade_in()
	if "--capture-menu-dynamics" in args:
		_capture_dynamics.call_deferred()
	elif "--menu-soak" in args:
		_menu_soak.call_deferred()
	elif "--capture-fade" in args:
		_capture_fade.call_deferred()
	elif "--capture-flow" in args:
		_capture_flow.call_deferred()
	elif "--capture-menu" in args:
		_capture_and_quit(_arg_after(args, "--capture-menu", "menu_v2.png"))
	elif "--capture-settings" in args:
		_capture_and_quit(_arg_after(args, "--capture-settings", "menu_v2_settings.png"))
	elif "--autoplay" in args:
		GameManager.start_race.call_deferred()


func _tex(path: String) -> Texture2D:
	var tex := load(path) as Texture2D
	if tex != null:
		return tex
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return ImageTexture.create_from_image(img) if img != null else null


func _process(delta: float) -> void:
	_t += delta
	if _rig != null and is_instance_valid(_rig):
		# 整组轻摆；乌龟/壳跟着 Q 弹，不改变任何游戏状态。
		_rig.position = _rig_base + Vector2(0, sin(_t * 1.15) * 4.0)
		_rig.rotation = deg_to_rad(sin(_t * 0.8) * 0.7)
		_rig.scale = _rig_scale * (1.0 + 0.008 * sin(_t * 2.1))
	if _badge != null and is_instance_valid(_badge):
		_badge.position = _badge_base + Vector2(0, sin(_t * 1.1) * 4.0)
	if not _race_warm_done:
		_race_warm_done = RaceScript.warm_textures_step(1)
	queue_redraw()


func _draw() -> void:
	var view := get_viewport_rect().size
	# 背景：已有的海岛场景铺满，慢漂移 + 奶油薄纱；不切横条。
	if _bg_tex != null:
		var drift := 26.0 * sin(_t * 0.13)
		draw_texture_rect(_bg_tex,
			Rect2(-40.0 + drift, -22.0, view.x + 80.0,
				(view.x + 80.0) * 0.5625), false, Color(1, 1, 1, 0.96))
	else:
		draw_rect(Rect2(Vector2.ZERO, view), Color(0.72, 0.86, 0.93))
	# 奶油薄纱：背景只作衬托。
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.98, 0.94, 0.85, 0.38))
	# 底部文字区渐变（不是面板），保证菜单对比度。
	draw_polygon(PackedVector2Array([
		Vector2(0, view.y * 0.56), Vector2(view.x, view.y * 0.56),
		Vector2(view.x, view.y), Vector2(0, view.y),
	]), PackedColorArray([
		Color(0.98, 0.94, 0.85, 0.0), Color(0.98, 0.94, 0.85, 0.0),
		Color(0.98, 0.94, 0.85, 0.62), Color(0.98, 0.94, 0.85, 0.62),
	]))
	draw_rect(Rect2(0, view.y * 0.88, view.x, view.y * 0.12),
		Color(0.86, 0.72, 0.52, 0.14))
	# 中央卡面的软阴影：卡是 UI参考图2 A 区的“兔子举龟”，不是贴纸。
	if _badge != null and is_instance_valid(_badge) and _badge.visible:
		var bp: Vector2 = _badge.position + _badge.size * 0.5
		draw_set_transform(Vector2(bp.x, _badge.position.y + _badge.size.y - 8.0),
			0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, _badge.size.x * 0.56,
			Color(0.03, 0.07, 0.09, 0.18))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _build_ui() -> void:
	if not _focusables.is_empty():
		var owner := get_viewport().gui_get_focus_owner()
		var idx := _focusables.find(owner)
		if idx >= 0:
			_focus_index = idx
	if _root != null and is_instance_valid(_root):
		remove_child(_root)
		_root.queue_free()
	_root = null
	_focusables.clear()
	var layer := Control.new()
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root = layer

	if _settings_open:
		var shade := ColorRect.new()
		shade.color = Color(0.02, 0.045, 0.07, 0.62)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.mouse_filter = Control.MOUSE_FILTER_STOP
		layer.add_child(shade)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.add_child(center)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 16)
		center.add_child(box)
		_build_settings(box)
		_grab_focus.call_deferred()
		return

	_build_main(layer)
	if _quit_confirm_open:
		_build_quit_confirm(layer)
	_grab_focus.call_deferred()


func _build_main(layer: Control) -> void:
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 0)
	layer.add_child(vb)
	vb.add_child(_spacer(18))
	# LOGO：小尺寸放顶部，不抢中央角色。
	var logo_center := CenterContainer.new()
	logo_center.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(logo_center)
	# 标题不用旧 LOGO 图：用已授权的犬仓丘丸直接排版，引擎字体渲染。
	var title_box := VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", -8)
	title_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	logo_center.add_child(title_box)
	var line1 := Label.new()
	line1.text = "TURBBIT"
	line1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line1.add_theme_font_size_override("font_size", 54)
	if Locale.heading_font != null:
		line1.add_theme_font_override("font", Locale.heading_font)
	line1.add_theme_color_override("font_color", Color(1.0, 0.82, 0.36))
	line1.add_theme_color_override("font_outline_color", Color(0.16, 0.09, 0.05))
	line1.add_theme_constant_override("outline_size", 10)
	title_box.add_child(line1)
	var line2 := Label.new()
	line2.text = "BRO!"
	line2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line2.add_theme_font_size_override("font_size", 68)
	if Locale.heading_font != null:
		line2.add_theme_font_override("font", Locale.heading_font)
	line2.add_theme_color_override("font_color", Color(1.0, 0.78, 0.28))
	line2.add_theme_color_override("font_outline_color", Color(0.16, 0.09, 0.05))
	line2.add_theme_constant_override("outline_size", 12)
	title_box.add_child(line2)
	var sub := Label.new()
	sub.text = "THE GREAT SHELL CHASE"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.42, 0.28, 0.15))
	sub.add_theme_color_override("font_outline_color", Color(0.99, 0.95, 0.86))
	sub.add_theme_constant_override("outline_size", 3)
	title_box.add_child(sub)
	# 中央角色区留给 rig + 药水；文字在它下面。
	vb.add_child(_spacer(430))
	var opts := VBoxContainer.new()
	opts.alignment = BoxContainer.ALIGNMENT_CENTER
	opts.add_theme_constant_override("separation", 12)
	opts.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(opts)
	var recover := _option(opts, "menu.recover_bro", _on_start)
	var tune := _option(opts, "menu.tune_state", _on_settings)
	var leave := _option(opts, "menu.leave_it", _open_quit_confirm)
	_focusables = [recover, tune, leave]
	for i in _focusables.size():
		var prev: Button = _focusables[(i - 1 + _focusables.size()) % _focusables.size()]
		var nxt: Button = _focusables[(i + 1) % _focusables.size()]
		_focusables[i].focus_neighbor_top = _focusables[i].get_path_to(prev)
		_focusables[i].focus_neighbor_bottom = _focusables[i].get_path_to(nxt)
	vb.add_child(_spacer(34))


func _option(parent: VBoxContainer, key: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = Locale.t(key)
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(470, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 38)
	if Locale.heading_font != null:
		b.add_theme_font_override("font", Locale.heading_font)
	b.add_theme_color_override("font_color", OPT_UNSEL)
	b.add_theme_color_override("font_hover_color", OPT_SEL)
	b.add_theme_color_override("font_focus_color", OPT_SEL)
	b.add_theme_color_override("font_pressed_color", OPT_SEL)
	b.add_theme_color_override("font_outline_color", OPT_DARK)
	b.add_theme_constant_override("outline_size", 7)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.set_meta("base_text", Locale.t(key))
	b.focus_entered.connect(_on_option_focus.bind(b))
	b.focus_exited.connect(_on_option_blur.bind(b))
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	b.button_down.connect(func() -> void: _press_scale(b, 0.93))
	b.button_up.connect(func() -> void: _press_scale(b, 1.0))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _on_option_focus(b: Button) -> void:
	AudioManager.play_or("ui_move", "", -8.0)
	_selected = b
	for x in _focusables:
		if not is_instance_valid(x):
			continue
		var base := String(x.get_meta("base_text", x.text))
		x.text = ("▶  " + base) if x == b else base
		x.add_theme_color_override("font_color", OPT_SEL if x == b else OPT_UNSEL)
		_scale_to(x, 1.08 if x == b else 1.0, 0.15)


func _on_option_blur(b: Button) -> void:
	if _selected == b:
		return
	_scale_to(b, 1.0, 0.15)


func _scale_to(b: Button, s: float, dur: float) -> void:
	if not is_instance_valid(b):
		return
	b.pivot_offset = b.size * 0.5
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2(s, s), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _press_scale(b: Button, s: float) -> void:
	if not is_instance_valid(b):
		return
	b.pivot_offset = b.size * 0.5
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2(s, s), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _build_settings(box: VBoxContainer) -> void:
	# 和主菜单同一套：纯文字行 + ▶ + 120–200 ms 缩放，不再用纸面板/图片按钮。
	var title := Label.new()
	title.text = Locale.t("settings.title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	if Locale.heading_font != null:
		title.add_theme_font_override("font", Locale.heading_font)
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	title.add_theme_color_override("font_outline_color", OPT_DARK)
	title.add_theme_constant_override("outline_size", 10)
	box.add_child(title)
	box.add_child(_spacer(22))
	var language := _text_action(box,
		Locale.t("menu.language") + "   [L]", _on_toggle_language)
	var fullscreen := _text_action(box,
		Locale.t("settings.fullscreen_on" if Locale.fullscreen \
			else "settings.fullscreen_off"), _on_toggle_fullscreen)
	var back := _text_action(box, Locale.t("settings.back_button"), _on_back)
	_focusables = [language, fullscreen, back]
	for i in _focusables.size():
		var prev: Button = _focusables[(i - 1 + _focusables.size()) % _focusables.size()]
		var nxt: Button = _focusables[(i + 1) % _focusables.size()]
		_focusables[i].focus_neighbor_top = _focusables[i].get_path_to(prev)
		_focusables[i].focus_neighbor_bottom = _focusables[i].get_path_to(nxt)
	box.add_child(_spacer(18))
	var hint := Label.new()
	hint.text = Locale.t("settings.keys")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86, 0.90))
	hint.add_theme_color_override("font_outline_color", Color(0.02, 0.045, 0.07, 0.85))
	hint.add_theme_constant_override("outline_size", 3)
	box.add_child(hint)


func _text_action(parent: VBoxContainer, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(560, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 32)
	if Locale.heading_font != null:
		b.add_theme_font_override("font", Locale.heading_font)
	b.add_theme_color_override("font_color", OPT_UNSEL)
	b.add_theme_color_override("font_hover_color", OPT_SEL)
	b.add_theme_color_override("font_focus_color", OPT_SEL)
	b.add_theme_color_override("font_pressed_color", OPT_SEL)
	b.add_theme_color_override("font_outline_color", OPT_DARK)
	b.add_theme_constant_override("outline_size", 6)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.set_meta("base_text", text)
	b.focus_entered.connect(_on_option_focus.bind(b))
	b.focus_exited.connect(_on_option_blur.bind(b))
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	b.button_down.connect(func() -> void: _press_scale(b, 0.95))
	b.button_up.connect(func() -> void: _press_scale(b, 1.0))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _build_quit_confirm(layer: Control) -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0.01, 0.02, 0.03, 0.72)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	var title := Label.new()
	title.text = Locale.t("quit.title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	if Locale.heading_font != null:
		title.add_theme_font_override("font", Locale.heading_font)
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	title.add_theme_color_override("font_outline_color", OPT_DARK)
	title.add_theme_constant_override("outline_size", 10)
	box.add_child(title)
	var body := Label.new()
	body.text = Locale.t("quit.body")
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", 20)
	body.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84, 0.85))
	box.add_child(body)
	box.add_child(_spacer(10))
	var cancel := _text_action(box, Locale.t("quit.no"), _close_quit_confirm)
	var yes := _text_action(box, Locale.t("quit.yes"), _on_quit_yes)
	_focusables = [cancel, yes]


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key: int = event.keycode
	if key == 0:
		key = event.physical_keycode
	if _quit_confirm_open:
		if key in [KEY_ESCAPE, KEY_Q, KEY_BACKSPACE]:
			_close_quit_confirm()
			get_viewport().set_input_as_handled()
		return
	match key:
		KEY_L:
			Locale.toggle_language()
			get_viewport().set_input_as_handled()
		KEY_S:
			_settings_open = not _settings_open
			_refresh()
			get_viewport().set_input_as_handled()
		KEY_Q:
			_open_quit_confirm()
			get_viewport().set_input_as_handled()
		KEY_ESCAPE, KEY_BACKSPACE:
			if _settings_open:
				_settings_open = false
				_refresh()
			else:
				_open_quit_confirm()
			get_viewport().set_input_as_handled()


func _on_language_changed(_code: String) -> void:
	_refresh()


func _refresh() -> void:
	# 设置/退出确认页是纸面板；中央角色场景先收起来，别压在文字上。
	var show_scene := not _settings_open and not _quit_confirm_open
	if _rig != null and is_instance_valid(_rig):
		_rig.visible = show_scene
	if _slime != null and is_instance_valid(_slime):
		_slime.visible = show_scene
	if _badge != null and is_instance_valid(_badge):
		_badge.visible = show_scene
	_build_ui()


func _spacer(height: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


func _button(box: Container, text: String, cb: Callable, primary := false) -> Button:
	return _button_to(box, text, cb, primary)


func _button_to(box: Container, text: String, cb: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = text
	UiTheme.style_button(button, primary)
	button.pressed.connect(func() -> void:
		AudioManager.play("ui_confirm", -4.0)
		cb.call())
	box.add_child(button)
	return button


func _grab_focus() -> void:
	if _focusables.is_empty():
		return
	for b in _focusables:
		if not is_instance_valid(b):
			return
	var idx := clampi(_focus_index if not _quit_confirm_open else 0,
		0, _focusables.size() - 1)
	_focusables[idx].grab_focus()


func _on_start() -> void:
	if _starting:
		return
	_starting = true
	for b in _focusables:
		if is_instance_valid(b):
			b.disabled = true
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var rect := ColorRect.new()
	rect.color = Color(0.02, 0.045, 0.07, 0.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	var tw := create_tween()
	tw.tween_property(rect, "color:a", 1.0, 0.38)
	tw.tween_callback(func() -> void: GameManager.start_game_flow())


func _fade_in() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var rect := ColorRect.new()
	rect.color = Color(0.02, 0.045, 0.07, 1.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	var tw := create_tween()
	tw.tween_property(rect, "color:a", 0.0, 0.38)
	tw.tween_callback(layer.queue_free)


func _on_settings() -> void:
	_settings_open = true
	_focus_index = 0
	_refresh()


func _on_back() -> void:
	AudioManager.play_or("ui_back", "ui_confirm", -6.0)
	_settings_open = false
	_focus_index = 0
	_refresh()


func _on_toggle_language() -> void:
	Locale.toggle_language()


func _on_toggle_fullscreen() -> void:
	Locale.toggle_fullscreen()
	_refresh()


func _open_quit_confirm() -> void:
	AudioManager.play("ui_confirm", -6.0)
	_quit_confirm_open = true
	_refresh()


func _close_quit_confirm() -> void:
	AudioManager.play_or("ui_back", "ui_confirm", -6.0)
	_quit_confirm_open = false
	_refresh()


func _on_quit_yes() -> void:
	get_tree().quit()


func _arg_after(args: PackedStringArray, flag: String, fallback: String) -> String:
	var i := args.find(flag)
	if i >= 0 and i + 1 < args.size() and not args[i + 1].begins_with("--"):
		return args[i + 1]
	return fallback


func _capture_and_quit(file_name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save_shot(file_name)
	get_tree().quit(0)


func _capture_dynamics() -> void:
	await get_tree().create_timer(0.4).timeout
	var dir := ProjectSettings.globalize_path("res://screenshots/ai_art_completion")
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 12:
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(
			dir.path_join("menu_dyn_%02d.png" % i))
		await get_tree().create_timer(0.2).timeout
	print("CAPTURE menu dynamics ", dir)
	get_tree().quit(0)


func _menu_soak() -> void:
	var start := Time.get_ticks_msec()
	var samples: Array[float] = []
	for i in 18:
		await get_tree().create_timer(10.0).timeout
		var fps := Engine.get_frames_per_second()
		samples.append(fps)
		print("MENU SOAK t=%ds fps=%.1f" % [int((Time.get_ticks_msec() - start) / 1000.0), fps])
	var mn := 9999.0
	var mx := 0.0
	var sum := 0.0
	for v in samples:
		mn = minf(mn, v)
		mx = maxf(mx, v)
		sum += v
	print("MENU SOAK min=%.1f avg=%.1f max=%.1f" % [mn, sum / float(samples.size()), mx])
	get_tree().quit(0)


func _capture_fade() -> void:
	var dir := ProjectSettings.globalize_path("res://screenshots/ai_art_completion/menu_fade")
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 10:
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(
			dir.path_join("fade_%02d.png" % i))
		await get_tree().create_timer(0.05).timeout
	print("CAPTURE menu fade ", dir)
	get_tree().quit(0)


func _capture_flow() -> void:
	await get_tree().create_timer(0.6).timeout
	GameManager.story_seen = true
	if not _focusables.is_empty() and is_instance_valid(_focusables[0]):
		_focusables[0].pressed.emit()
	else:
		_on_start()


func _save_shot(file_name: String) -> void:
	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	var image := get_viewport().get_texture().get_image()
	var path := dir.path_join(file_name)
	image.save_png(path)
	print("CAPTURE ", path)
