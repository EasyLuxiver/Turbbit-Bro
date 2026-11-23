extends RefCounted
## 菜单/暂停/结算共用外观。
## 2026-11-21：面板和按钮改用制作人 UI 参考图里裁出的纸面/金色按钮纹理，
## 不再用程序画直线边框；悬停/按下/焦点/禁用四态仍然分开。

const PANEL_BG := Color(0.96, 0.90, 0.78, 1.0)
const PANEL_BORDER := Color(0.42, 0.29, 0.18, 1.0)
const TEXT := Color(0.23, 0.16, 0.10)
const GOLD := Color(0.90, 0.63, 0.18)

static var _tex_cache: Dictionary = {}


static func _tex(file_name: String) -> Texture2D:
	if _tex_cache.has(file_name):
		return _tex_cache[file_name]
	var path := "res://art_source/ui/crops_v2/" + file_name
	var t := load(path) as Texture2D
	if t == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			t = ImageTexture.create_from_image(img)
	_tex_cache[file_name] = t
	return t


## 2026-11-22：ComfyUI 生成的手绘九宫格边框。
static func _gen_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	var t: Texture2D = null
	if img != null:
		t = ImageTexture.create_from_image(img)
	_tex_cache[path] = t
	return t


static func _9slice(tex: Texture2D, tex_margin: float, pad_x: float,
		pad_y: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = tex_margin
	sb.texture_margin_right = tex_margin
	sb.texture_margin_top = tex_margin
	sb.texture_margin_bottom = tex_margin
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func style_button(button: Button, primary := false) -> void:
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(420, 62 if not primary else 70)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 32 if primary else 26)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", Color(0.38, 0.20, 0.05))
	button.add_theme_color_override("font_pressed_color", Color(0.30, 0.16, 0.04))
	button.add_theme_color_override("font_focus_color", GOLD)
	# 深棕字压在纸面/金色按钮上，加一圈浅色描边，缩到 1280 也读得清。
	button.add_theme_color_override("font_outline_color", Color(0.99, 0.96, 0.88))
	button.add_theme_constant_override("outline_size", 2)

	var paper := _tex("btn_paper_trans.png")
	var gold := _tex("btn_gold_trans.png")
	var gray := _tex("btn_gray_trans.png")
	var normal := _9slice(gold if (primary and gold != null) else paper, 18.0, 24.0, 12.0)
	button.add_theme_stylebox_override("normal", normal)

	var hover: StyleBox = normal.duplicate()
	if hover is StyleBoxTexture:
		(hover as StyleBoxTexture).modulate_color = Color(1.10, 1.06, 0.94)
	button.add_theme_stylebox_override("hover", hover)

	var pressed: StyleBox = normal.duplicate()
	if pressed is StyleBoxTexture:
		(pressed as StyleBoxTexture).modulate_color = Color(0.82, 0.76, 0.68)
	button.add_theme_stylebox_override("pressed", pressed)

	# 焦点不再画程序方框：按钮本体就是图片，键盘焦点靠字色变金。
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	if gray != null:
		button.add_theme_stylebox_override("disabled",
			_9slice(gray, 14.0, 24.0, 12.0))
	else:
		button.add_theme_stylebox_override("disabled", _box(
			Color(0.86, 0.82, 0.72, 0.8), Color(0.55, 0.47, 0.36), 2))


static func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(10)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box


## HUD 卡片：同一张纸面，小内边距。
static func card_style() -> StyleBox:
	# HUD 卡片很小，纸面毛边会显得破；用干净奶油底 + 细棕边。
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = PANEL_BORDER
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


## HUD 键帽：纸按钮小 9-slice，文字仍由 Godot 渲染。
static func keycap_style() -> StyleBox:
	var tex := _tex("btn_paper_trans.png")
	if tex != null:
		return _9slice(tex, 14.0, 8.0, 2.0)
	return _box(PANEL_BG, PANEL_BORDER, 2)


static func panel_style() -> StyleBox:
	var tex := _tex("paper_panel_clean.png")
	if tex != null:
		# 纸面 9-slice：毛边保留，中间只拉伸纯纸色。
		var sb := _9slice(tex, 18.0, 44.0, 30.0)
		return sb
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = PANEL_BORDER
	box.set_border_width_all(3)
	box.set_corner_radius_all(16)
	box.content_margin_left = 36
	box.content_margin_right = 36
	box.content_margin_top = 26
	box.content_margin_bottom = 26
	return box


static func make_label(text: String, size: int, color := TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
