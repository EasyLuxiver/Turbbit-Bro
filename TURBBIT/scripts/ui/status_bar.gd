extends Control
## 状态条：背景 + 填充 + 右侧欠债段。原生绘制，高度固定 8 px。

var value := 0.0
var max_value := 100.0
var debt := 0.0
var fill_color := Color(0.45, 0.95, 1.0)


func _ready() -> void:
	custom_minimum_size = Vector2(108, 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_state(v: float, d: float, color: Color) -> void:
	value = v
	debt = d
	fill_color = color
	queue_redraw()


func _draw() -> void:
	var h := size.y
	draw_rect(Rect2(0, 0, size.x, h), Color(0.12, 0.16, 0.2, 0.9))
	var m := maxf(max_value, 1.0)
	var fw := clampf(value / m, 0.0, 1.0) * size.x
	if fw > 0.5:
		draw_rect(Rect2(0, 0, fw, h), fill_color)
	if debt > 0.0:
		var dw := clampf(debt / m, 0.0, 1.0) * size.x
		draw_rect(Rect2(size.x - dw, 0, dw, h), Color(0.45, 0.1, 0.1, 0.95))
