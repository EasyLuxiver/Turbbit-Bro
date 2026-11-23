extends RefCounted
## 统一的文字选项样式：平时只有字；悬停/选中刷一道白色毛笔笔触，字翻成墨色。

const BRUSH := preload("res://assets/ui/brush_white.png")
const CREAM := Color(1.0, 0.96, 0.84)
const INK := Color(0.14, 0.07, 0.05)
## 打开界面时不要默认亮起选中态；等玩家真的动鼠标/按键后再启用笔触。
static var armed := false


static func reset() -> void:
	armed = false


static func arm() -> void:
	armed = true


static func refresh(b: Button) -> void:
	if b == null or not is_instance_valid(b):
		return
	if not b.has_meta("brush_size"):
		return
	apply(b, int(b.get_meta("brush_size")))


static func apply(b: Button, font_size: int) -> void:
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if Locale.heading_font != null:
		b.add_theme_font_override("font", Locale.heading_font)
	b.set_meta("brush_size", font_size)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", CREAM)
	# 制作人 2026-11-23：选中不改字色，只加白色笔触。
	b.add_theme_color_override("font_hover_color", CREAM)
	b.add_theme_color_override("font_focus_color", CREAM)
	b.add_theme_color_override("font_pressed_color", Color(0.55, 0.18, 0.12))
	b.add_theme_color_override("font_outline_color", Color(0.10, 0.05, 0.03, 0.92))
	b.add_theme_constant_override("outline_size", 6)
	var brush := StyleBoxTexture.new()
	brush.texture = BRUSH
	brush.modulate_color = Color(1.0, 1.0, 1.0, 0.55)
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
	var hot_style: StyleBox = brush if armed else empty
	b.add_theme_stylebox_override("hover", hot_style)
	b.add_theme_stylebox_override("focus", hot_style)

