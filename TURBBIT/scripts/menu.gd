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
var _credits_open := false
var _quit_confirm_open := false
var _root: Control
var _focusables: Array[Button] = []
var _focus_index := 0
var _starting := false
var _race_warm_done := false

var _t := 0.0
var _bg_tex: Texture2D
var _logo_tex: Texture2D
## 制作人 2026-11-23：主菜单换成 home.zip 的分层整图。
var _home_sky: Texture2D
var _home_mid: Texture2D
var _home_ground: Texture2D
var _home_vignette: Texture2D
var _home_bottle: Texture2D
var _home_blob: Texture2D
var _start_btn: Button
var _option_buttons: Array[Button] = []
var _layers_ready := false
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
	# 主菜单分层整图（home.zip）。旧的海岛背景/拆件 rig/史莱姆不再用于主菜单。
	_home_sky = _tex("res://assets/menu/home/6.png")
	_home_mid = _tex("res://assets/menu/home/5.png")
	_home_ground = _tex("res://assets/menu/home/2.png")
	_home_vignette = _tex("res://assets/menu/home/1.png")
	_home_bottle = _tex("res://assets/menu/home/4.png")
	_home_blob = _tex("res://assets/menu/home/3.png")
	_layers_ready = _home_sky != null and _home_blob != null
	var args := OS.get_cmdline_user_args()
	for a in args:
		if String(a).begins_with("--menu-focus="):
			_focus_index = clampi(int(String(a).substr(13)), 0, 3)
	if "--settings" in args or "--capture-settings" in args:
		_settings_open = true
	if "--capture-credits" in args:
		_credits_open = true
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
	elif "--capture-credits" in args:
		_capture_and_quit(_arg_after(args, "--capture-credits", "menu_v2_credits.png"))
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
	if _menu_shown():
		_layout_main(get_viewport_rect().size)
	if not _race_warm_done:
		_race_warm_done = RaceScript.warm_textures_step(1)
	queue_redraw()


func _menu_shown() -> bool:
	return not _settings_open and not _credits_open and not _quit_confirm_open


func _draw() -> void:
	var view := get_viewport_rect().size
	if not _layers_ready:
		draw_rect(Rect2(Vector2.ZERO, view), Color(0.58, 0.78, 0.97))
		return
	var sc := view.x / 1920.0
	var full := Vector2(1920, 1080)
	for tex in [_home_sky, _home_mid, _home_ground, _home_vignette]:
		if tex == null:
			continue
		draw_texture_rect(tex, Rect2(Vector2.ZERO, full * sc), false)
	# 药水瓶：轻微浮动 + 呼吸，不抢 START。
	if _home_bottle != null:
		var c := Vector2(812.0, 138.5)
		var off := Vector2(0.0, sin(_t * 1.05) * 5.0)
		var rot := sin(_t * 0.62) * 0.02
		var sca := 1.0 + 0.008 * sin(_t * 1.6)
		draw_set_transform(c * sc + off * sc, rot, Vector2(sca, sca) * sc)
		draw_texture_rect(_home_bottle, Rect2(-c, full), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 药水云（START）：比瓶子更慢、幅度更小；鼠标移上去只提亮一点。
	if _home_blob != null:
		var c2 := Vector2(978.5, 345.0)
		var hover := _start_btn != null and is_instance_valid(_start_btn) 			and _start_btn.has_focus()
		var off2 := Vector2(0.0, sin(_t * 0.85 + 0.6) * 3.0)
		var rot2 := sin(_t * 0.55) * 0.006
		var sca2 := 1.0 + (0.028 if hover else 0.012) * sin(_t * 1.25)
		var col := Color(1.06, 1.04, 1.04, 1.0) if hover else Color(1, 1, 1, 1)
		draw_set_transform(c2 * sc + off2 * sc, rot2, Vector2(sca2, sca2) * sc)
		draw_texture_rect(_home_blob, Rect2(-c2, full), false, col)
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

	if _credits_open:
		var shade := ColorRect.new()
		shade.color = Color(0.02, 0.045, 0.07, 0.66)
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
		_build_credits(box)
		_grab_focus.call_deferred()
		return

	_build_main(layer)
	if _quit_confirm_open:
		_build_quit_confirm(layer)
	_grab_focus.call_deferred()


func _build_main(layer: Control) -> void:
	# START = 画里的药水云本身：透明按钮盖在那块区域上。
	_start_btn = Button.new()
	_start_btn.flat = true
	_start_btn.focus_mode = Control.FOCUS_ALL
	_start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		_start_btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_start_btn.mouse_entered.connect(func() -> void: _start_btn.grab_focus())
	_start_btn.pressed.connect(_on_start)
	layer.add_child(_start_btn)
	# 下面三条：设置 / 制作人员名单 / 退出。默认奶油色条，悬停变紫色底。
	_option_buttons.clear()
	_option_buttons.append(_bar_option(layer, Locale.t("menu.settings"), _on_settings))
	_option_buttons.append(_bar_option(layer, Locale.t("menu.credits"), _on_credits))
	_option_buttons.append(_bar_option(layer, Locale.t("menu.quit"), _open_quit_confirm))
	_focusables.clear()
	_focusables.append(_start_btn)
	for b in _option_buttons:
		_focusables.append(b)
	for i in _focusables.size():
		var prev: Button = _focusables[(i - 1 + _focusables.size()) % _focusables.size()]
		var nxt: Button = _focusables[(i + 1) % _focusables.size()]
		_focusables[i].focus_neighbor_top = _focusables[i].get_path_to(prev)
		_focusables[i].focus_neighbor_bottom = _focusables[i].get_path_to(nxt)
	_layout_main(get_viewport_rect().size)


## 底部选项条：奶油底 + 墨线；hover/focus 时换成药水紫。
func _bar_option(layer: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if Locale.heading_font != null:
		b.add_theme_font_override("font", Locale.heading_font)
	# 平时只有字；鼠标移上去 / 键盘选中才出现这个边框。
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.84))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.96, 0.84))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.90, 0.60))
	b.add_theme_color_override("font_outline_color", Color(0.14, 0.06, 0.12, 0.92))
	b.add_theme_constant_override("outline_size", 6)
	var empty := StyleBoxEmpty.new()
	var hot := StyleBoxFlat.new()
	hot.bg_color = Color(0.46, 0.17, 0.72, 0.90)
	hot.border_color = Color(1.0, 0.93, 0.70, 0.95)
	hot.set_border_width_all(2)
	hot.set_corner_radius_all(7)
	hot.content_margin_left = 18
	hot.content_margin_right = 18
	for st in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, empty)
	b.add_theme_stylebox_override("hover", hot)
	b.add_theme_stylebox_override("focus", hot)
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	b.button_down.connect(func() -> void: _press_scale(b, 0.96))
	b.button_up.connect(func() -> void: _press_scale(b, 1.0))
	b.pressed.connect(cb)
	layer.add_child(b)
	return b


## 按 1920x1080 的原图坐标摆按钮，窗口缩放时保持同一排版。
func _layout_main(view: Vector2) -> void:
	if _start_btn == null or not is_instance_valid(_start_btn):
		return
	var sx := view.x / 1920.0
	var sy := view.y / 1080.0
	_start_btn.position = Vector2(648.0 * sx, 142.0 * sy)
	_start_btn.size = Vector2(661.0 * sx, 406.0 * sy)
	var i := 0
	for b in _option_buttons:
		if not is_instance_valid(b):
			continue
		b.position = Vector2(742.0 * sx, (756.0 + float(i) * 74.0) * sy)
		b.size = Vector2(520.0 * sx, 58.0 * sy)
		b.add_theme_font_size_override("font_size", maxi(20, int(round(44.0 * sy))))
		i += 1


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


## 制作人员名单：先占位，等名单定稿再换真实内容。
func _build_credits(box: VBoxContainer) -> void:
	var title := Label.new()
	title.text = Locale.t("credits.title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	if Locale.heading_font != null:
		title.add_theme_font_override("font", Locale.heading_font)
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	title.add_theme_color_override("font_outline_color", OPT_DARK)
	title.add_theme_constant_override("outline_size", 10)
	box.add_child(title)
	box.add_child(_spacer(22))
	var body := Label.new()
	body.text = Locale.t("credits.body")
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", 26)
	if Locale.heading_font != null:
		body.add_theme_font_override("font", Locale.heading_font)
	body.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86, 0.9))
	body.add_theme_color_override("font_outline_color", Color(0.02, 0.045, 0.07, 0.85))
	body.add_theme_constant_override("outline_size", 3)
	box.add_child(body)
	box.add_child(_spacer(18))
	var back := _text_action(box, Locale.t("settings.back_button"), _on_back_credits)
	_focusables = [back]


func _on_credits() -> void:
	_credits_open = true
	_focus_index = 0
	_refresh()


func _on_back_credits() -> void:
	AudioManager.play_or("ui_back", "ui_confirm", -6.0)
	_credits_open = false
	_focus_index = 0
	_refresh()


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
	if _credits_open:
		if key in [KEY_ESCAPE, KEY_BACKSPACE]:
			_on_back_credits()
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
		KEY_C:
			_on_credits()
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
