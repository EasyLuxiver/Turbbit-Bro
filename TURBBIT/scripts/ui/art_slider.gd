extends Control
## 设置页的音量滑条：条和滑块都用制作人的设置包素材，拖动条区域改值。

signal changed(v: float)

const BAR := preload("res://assets/menu/settings/bar.png")
const KNOB := preload("res://assets/menu/settings/knob.png")
## 素材已裁成自己的区域：条 747x38，滑块 114x170。
const BAR_W := 747.0
const KNOB_W := 114.0
const KNOB_H := 170.0
const KNOB_DX := 0.0

var value := 0.65
var _dragging := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _draw() -> void:
	draw_texture_rect(BAR, Rect2(Vector2.ZERO, size), false)
	var sc := size.x / BAR_W
	var kw := KNOB_W * sc
	var kh := KNOB_H * sc
	var travel := size.x - kw
	var x := clampf(value, 0.0, 1.0) * travel
	var y := -124.0 * sc
	draw_texture_rect(KNOB, Rect2(x + KNOB_DX, y, kw, kh), false)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if _dragging:
			_set_from_x(event.position.x)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_set_from_x(event.position.x)
		accept_event()


func _set_from_x(x: float) -> void:
	var sc := size.x / BAR_W
	var kw := KNOB_W * sc
	var travel := maxf(size.x - kw, 1.0)
	value = clampf((x - kw * 0.5) / travel, 0.0, 1.0)
	changed.emit(value)
	queue_redraw()


func set_silent(v: float) -> void:
	value = clampf(v, 0.0, 1.0)
	queue_redraw()
