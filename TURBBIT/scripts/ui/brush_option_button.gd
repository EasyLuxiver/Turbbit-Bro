extends RefCounted
## 统一的文字选项样式：平时只有字；悬停/选中刷一道白色毛笔笔触，字翻成墨色。

const BRUSH := preload("res://assets/ui/brush_white.png")
const CREAM := Color(1.0, 0.96, 0.84)
const INK := Color(0.14, 0.07, 0.05)


static func apply(b: Button, font_size: int) -> void:
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if Locale.heading_font != null:
		b.add_theme_font_override("font", Locale.heading_font)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_color_override("font_pressed_color", Color(0.55, 0.18, 0.12))
	b.add_theme_color_override("font_outline_color", Color(0.10, 0.05, 0.03, 0.92))
	b.add_theme_constant_override("outline_size", 6)
	var brush := StyleBoxTexture.new()
	brush.texture = BRUSH
	# 整张笔触拉伸到按钮宽度；不切九宫格，避免小按钮上切片被吃掉。
	brush.texture_margin_left = 0
	brush.texture_margin_right = 0
	brush.texture_margin_top = 0
	brush.texture_margin_bottom = 0
	brush.content_margin_left = 26
	brush.content_margin_right = 26
	brush.content_margin_top = 12
	brush.content_margin_bottom = 12
	b.custom_minimum_size = Vector2(0, 54)
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, empty)
	b.add_theme_stylebox_override("hover", brush)
	b.add_theme_stylebox_override("focus", brush)
	# 有些状态组合下 Button 不会自己切 focus 字色；直接跟着焦点翻色，保证白笔触上是墨字。
	b.focus_entered.connect(func() -> void:
		b.add_theme_color_override("font_color", INK))
	b.focus_exited.connect(func() -> void:
		b.add_theme_color_override("font_color", CREAM))
