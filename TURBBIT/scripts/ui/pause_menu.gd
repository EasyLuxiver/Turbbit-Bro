extends CanvasLayer
## 暂停菜单：继续 / 重新开始 / 返回主菜单。
## 2026-11-21：改成和主菜单同一套纯文字风格：深色遮罩 + 标题字 + ▶ 行，
## 不再用纸面板/9-slice 图片按钮。ESC / R / M 仍只是快捷键。
## 语言切换时原地重建文字，不丢暂停状态。

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const BroPortraitScript = preload("res://scripts/ui/bro_portrait.gd")
const SettingsPanelScript = preload("res://scripts/ui/settings_panel.gd")

const OPT_UNSEL := Color(1.0, 0.96, 0.88)
const OPT_SEL := Color(1.0, 0.82, 0.42)
const OPT_DARK := Color(0.10, 0.06, 0.03)

var _root: Control
var _resume_button: Button
var _widgets: Array[Button] = []
const HELP_PAGES := 7
var _help_page := 0
var _help_body: Label
var _help_page_label: Label
var _help_prev: Button
var _help_next: Button
var _was_paused := false
var _hud: Control
var _settings_panel: Control
var _settings_open := false


func _ready() -> void:
	# 盖过教学 HUD（layer=35），暂停菜单永远在最前。
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	# HUD 在 CanvasLayer 1；暂停层虽然更高，但奶油卡会透出来抢视线。
	# 暂停时整块隐藏，恢复时还原，不做半透明“还活着”的状态。
	var host := get_parent().get_parent()
	if host != null and host.get("hud") != null:
		_hud = host.hud
	_locale_changed()
	Locale.language_changed.connect(_locale_changed)


func _process(_delta: float) -> void:
	var paused := GameManager.state == GameManager.GameState.PAUSED
	visible = paused
	if _hud != null and is_instance_valid(_hud):
		_hud.visible = not paused
	if paused and not _was_paused:
		_rebuild()
		if _resume_button != null and is_instance_valid(_resume_button):
			_resume_button.grab_focus.call_deferred()
	_was_paused = paused


func _locale_changed(_code: String = "") -> void:
	if visible:
		_rebuild()
		if _settings_open and _root != null and is_instance_valid(_root):
			_root.visible = false


func _rebuild() -> void:
	if _root != null and is_instance_valid(_root):
		remove_child(_root)
		_root.queue_free()
	_root = null
	_widgets.clear()

	var layer := Control.new()
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root = layer

	var shade := ColorRect.new()
	layer.visible = not _settings_open
	# 游戏画面半透明可见；不做纸面板，保持和主菜单一致的“场景 + 文字”。
	shade.color = Color(0.01, 0.02, 0.03, 0.66)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var pause_title := _label(Locale.t("pause.title"), 64, UiTheme.GOLD)
	pause_title.add_theme_constant_override("outline_size", 12)
	box.add_child(pause_title)
	box.add_child(_label(Locale.t("pause.breath"), 22,
		Color(0.92, 0.90, 0.84, 0.82)))
	box.add_child(_spacer(18))
	_resume_button = _text_button(box, Locale.t("pause.resume"),
		func() -> void: GameManager.toggle_pause(), true)
	var settings := _text_button(box, Locale.t("pause.settings"),
		func() -> void: _open_settings())
	var restart := _text_button(box, Locale.t("pause.restart"),
		func() -> void: GameManager.start_race())
	var menu := _text_button(box, Locale.t("pause.menu"),
		func() -> void: GameManager.go_to_menu())
	var main_buttons := [_resume_button, settings, restart, menu]
	for i in main_buttons.size():
		var prev: Button = main_buttons[(i - 1 + main_buttons.size()) % main_buttons.size()]
		var nxt: Button = main_buttons[(i + 1) % main_buttons.size()]
		main_buttons[i].focus_neighbor_top = main_buttons[i].get_path_to(prev)
		main_buttons[i].focus_neighbor_bottom = main_buttons[i].get_path_to(nxt)
	# FEEL-09 P1-A：帮助直接铺在暂停页，随时可重看，不新增按钮。
	box.add_child(_spacer(24))
	# 制作人 2026-11-24：标题旁边也换成乌龟头像（新头像包），不再用旧龟壳图。
	var help_row := HBoxContainer.new()
	help_row.alignment = BoxContainer.ALIGNMENT_CENTER
	help_row.add_theme_constant_override("separation", 10)
	box.add_child(help_row)
	var help_icon = BroPortraitScript.new()
	help_icon.role = "turtle"
	help_icon.custom_minimum_size = Vector2(46, 46)
	help_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	help_row.add_child(help_icon)
	var help_title := _label(Locale.t("pause.help_title"), 24, UiTheme.GOLD)
	help_row.add_child(help_title)
	_help_body = _label("", 19, Color(0.92, 0.90, 0.84, 0.88))
	_help_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help_body.custom_minimum_size = Vector2(760, 0)
	_help_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_help_body)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 18)
	box.add_child(nav)
	_help_prev = _help_arrow(nav, "◀", -1)
	_help_page_label = _label("", 18, Color(0.86, 0.84, 0.78, 0.72))
	_help_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help_page_label.custom_minimum_size = Vector2(52, 0)
	nav.add_child(_help_page_label)
	_help_next = _help_arrow(nav, "▶", 1)
	_set_help_page(_help_page)
	box.add_child(_spacer(16))
	box.add_child(_label(Locale.t("pause.keys"), 19,
		Color(0.90, 0.88, 0.82, 0.78)))


## 暂停里打开设置：用主菜单同款设置面板，盖在暂停菜单上；关掉回到暂停。
func _open_settings() -> void:
	if _settings_panel != null and is_instance_valid(_settings_panel):
		return
	_settings_open = true
	# 设置打开时把暂停菜单藏掉：语言切换会重建暂停根节点，
	# 新根节点会排在设置面板上面，看起来就是“弹出了两个暂停菜单”。
	if _root != null and is_instance_valid(_root):
		_root.visible = false
	_settings_panel = SettingsPanelScript.new()
	_settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_settings_panel)
	_settings_panel.closed.connect(func() -> void:
		if _settings_panel != null and is_instance_valid(_settings_panel):
			_settings_panel.queue_free()
		_settings_panel = null
		_settings_open = false
		if _root != null and is_instance_valid(_root):
			_root.visible = GameManager.state == GameManager.GameState.PAUSED)


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if Locale.heading_font != null and font_size >= 24:
		label.add_theme_font_override("font", Locale.heading_font)
	if color.get_luminance() > 0.35:
		label.add_theme_color_override("font_outline_color", OPT_DARK)
		label.add_theme_constant_override("outline_size", 6)
	return label


func _text_button(parent: VBoxContainer, text: String, cb: Callable,
		primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(560, 58)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 38 if primary else 34)
	if Locale.heading_font != null:
		b.add_theme_font_override("font", Locale.heading_font)
	b.add_theme_color_override("font_color", OPT_SEL if primary else OPT_UNSEL)
	b.add_theme_color_override("font_hover_color", OPT_SEL)
	b.add_theme_color_override("font_focus_color", OPT_SEL)
	b.add_theme_color_override("font_pressed_color", OPT_SEL)
	b.add_theme_color_override("font_outline_color", OPT_DARK)
	b.add_theme_constant_override("outline_size", 7)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.set_meta("base_text", text)
	b.focus_entered.connect(func() -> void: _focus_row(b))
	b.focus_exited.connect(func() -> void: _blur_row(b))
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	b.button_down.connect(func() -> void: _scale_row(b, 0.95))
	b.button_up.connect(func() -> void: _scale_row(b, 1.0))
	b.pressed.connect(cb)
	parent.add_child(b)
	_widgets.append(b)
	return b


func _focus_row(b: Button) -> void:
	for x in _widgets:
		if not is_instance_valid(x) or not x.has_meta("base_text"):
			continue
		x.text = ("▶  " + String(x.get_meta("base_text", x.text))) if x == b \
			else String(x.get_meta("base_text", x.text))
		x.add_theme_color_override("font_color", OPT_SEL if x == b else OPT_UNSEL)
		_scale_row(x, 1.06 if x == b else 1.0)


func _blur_row(b: Button) -> void:
	if not b.has_focus():
		_scale_row(b, 1.0)


func _scale_row(b: Button, s: float) -> void:
	if not is_instance_valid(b):
		return
	b.pivot_offset = b.size * 0.5
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2(s, s), 0.15).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_OUT)


func _help_arrow(parent: HBoxContainer, text: String, dir: int) -> Button:
	# 翻页箭头就是文字，不画程序方框/纸片；鼠标可点，键盘焦点留在三条主选项。
	var button := Button.new()
	button.text = text
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(52, 40)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42, 0.82))
	button.add_theme_color_override("font_hover_color", UiTheme.GOLD)
	button.add_theme_color_override("font_pressed_color", UiTheme.GOLD)
	button.add_theme_color_override("font_disabled_color", Color(0.55, 0.53, 0.50, 0.35))
	button.pressed.connect(func() -> void: _set_help_page(_help_page + dir))
	parent.add_child(button)
	_widgets.append(button)
	return button


func _set_help_page(page: int) -> void:
	_help_page = clampi(page, 0, HELP_PAGES - 1)
	if _help_body == null or _help_page_label == null:
		return
	_help_body.text = Locale.t("pause.help_page_%d" % (_help_page + 1))
	_help_page_label.text = "%d/%d" % [_help_page + 1, HELP_PAGES]
	if _help_prev != null:
		_help_prev.disabled = _help_page <= 0
	if _help_next != null:
		_help_next.disabled = _help_page >= HELP_PAGES - 1


func _spacer(height: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer
