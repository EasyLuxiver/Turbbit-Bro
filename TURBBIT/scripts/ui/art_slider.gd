extends Control
## 设置页的音量滑条：条和滑块都用制作人的设置包素材，拖动条区域改值。

signal changed(v: float)
## 2026-12-02（制作人）：拖动松手给一个反馈音，玩家才知道音量设到了多大。
signal released(v: float)

const BAR := preload("res://assets/menu/settings/bar.png")
const KNOB := preload("res://assets/menu/settings/knob.png")
## 素材已裁成自己的区域：条 747x38，滑块 114x170。
const BAR_W := 747.0
const BAR_H := 38.0
const KNOB_W := 114.0
const KNOB_H := 170.0
const KNOB_DX := 0.0
## 滑块画在条上方 124px；控件本身要够高，否则抓不到滑块（只能点条）。
const KNOB_LIFT := 130.0
## 素材里黑线的左右端点（747 宽的像素位置）：音符中心正好压在这里。
const BAR_LINE_X0 := 6.0 / 747.0
const BAR_LINE_X1 := 744.0 / 747.0

var value := 0.65
var _dragging := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _draw() -> void:
	var sc := size.x / BAR_W
	var bar_h := BAR_H * sc
	var bar_y := size.y - bar_h
	draw_texture_rect(BAR, Rect2(0.0, bar_y, size.x, bar_h), false)
	var kw := KNOB_W * sc
	var kh := KNOB_H * sc
	# 音符滑块的中心对齐黑线端点：0 在黑线最左、1 在最右（允许滑块探出条外）。
	var line_x := size.x * (BAR_LINE_X0 + (BAR_LINE_X1 - BAR_LINE_X0)
		* clampf(value, 0.0, 1.0))
	var x := line_x - kw * 0.5
	var y := bar_y - 124.0 * sc
	draw_texture_rect(KNOB, Rect2(x + KNOB_DX, y, kw, kh), false)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var was_dragging := _dragging
		_dragging = event.pressed
		if _dragging:
			_set_from_x(event.position.x)
		elif was_dragging:
			released.emit(value)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_set_from_x(event.position.x)
		accept_event()


func _set_from_x(x: float) -> void:
	var f := x / maxf(size.x, 1.0)
	value = clampf((f - BAR_LINE_X0) / maxf(BAR_LINE_X1 - BAR_LINE_X0, 0.0001),
		0.0, 1.0)
	changed.emit(value)
	queue_redraw()


func set_silent(v: float) -> void:
	value = clampf(v, 0.0, 1.0)
	queue_redraw()
