extends Control
## 三格图标状态：氧气=气泡，体力=拳头；支持部分填充与欠债变灰。

var kind := "oxygen"
var value := 100.0
var max_value := 100.0
var debt := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(78, 18)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_state(v: float, d: float) -> void:
	value = v
	debt = d
	queue_redraw()


func _draw() -> void:
	var frac := clampf(value / maxf(max_value, 1.0), 0.0, 1.0)
	var debt_frac := clampf(debt / maxf(max_value, 1.0), 0.0, 1.0)
	for i in 3:
		var c := Vector2(12.0 + i * 26.0, size.y * 0.5)
		var fill := clampf(frac * 3.0 - i, 0.0, 1.0)
		var owed := clampf(debt_frac * 3.0 - (2 - i), 0.0, 1.0)
		var base := Color(0.22, 0.24, 0.26, 0.95)
		var on := Color(0.45, 0.95, 1.0) if kind == "oxygen" else Color(1.0, 0.74, 0.54)
		var col := on.lerp(base, 1.0 - (0.35 + 0.65 * fill))
		# 欠债：从右往左盖灰
		if owed > 0.0:
			col = col.lerp(Color(0.42, 0.36, 0.34), owed)
		if kind == "oxygen":
			draw_circle(c, 8.0, Color(0.08, 0.12, 0.16, 0.9))
			draw_circle(c, 6.8, col)
		else:
			draw_circle(c, 8.0, Color(0.10, 0.08, 0.07, 0.95))
			draw_circle(c, 6.8, col)
			for k in 3:
				draw_line(c + Vector2(-3.5 + k * 3.5, -3.5),
					c + Vector2(-3.5 + k * 3.5, -0.5),
					Color(0.10, 0.08, 0.07, 0.85), 1.2)
			draw_line(c + Vector2(-4.5, 1.5), c + Vector2(4.5, 1.5),
				Color(0.10, 0.08, 0.07, 0.85), 1.2)
