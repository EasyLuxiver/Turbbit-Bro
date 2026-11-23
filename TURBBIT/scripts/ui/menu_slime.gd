extends Control
## 主菜单史莱姆药水：紫色黏稠 blobs + 拉丝滴落 + 高光；只做表现，不改任何状态。

var t := 0.0
var center := Vector2(800.0, 380.0)
var scale_mul := 1.0

const DARK := Color(0.20, 0.10, 0.34)
const MID := Color(0.52, 0.33, 0.86)
const LIGHT := Color(0.72, 0.56, 1.00)
const GLOSS := Color(0.96, 0.94, 1.0, 0.85)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var s := scale_mul
	var c := center
	# 底部积药：椭圆 + 高光，读作史莱姆，不是黑块。
	_draw_blob(c + Vector2(0, 128) * s, Vector2(150, 30) * s, 0.0)
	_draw_blob(c + Vector2(-96, 122) * s, Vector2(58, 20) * s, 1.2)
	_draw_blob(c + Vector2(102, 124) * s, Vector2(64, 22) * s, 2.1)
	# 头肩上的药水块。
	var blobs := [
		[Vector2(-72, -96), 34.0], [Vector2(38, -112), 30.0],
		[Vector2(-14, -66), 28.0], [Vector2(92, -58), 26.0],
		[Vector2(-96, -34), 24.0], [Vector2(52, -18), 22.0],
	]
	for i in blobs.size():
		var p: Vector2 = blobs[i][0] * s
		var r: float = float(blobs[i][1]) * s
		var wob := Vector2(sin(t * 0.9 + i * 1.3), cos(t * 1.1 + i)) * 2.0 * s
		_draw_blob(c + p + wob, Vector2(r, r * 0.94), float(i))
	# 拉丝滴落：从几个块往下，长度缓慢呼吸。
	for i in 4:
		var p2: Vector2 = blobs[i][0] * s
		var start := c + p2 + Vector2(8.0 * s, 18.0 * s)
		var length := (34.0 + 20.0 * absf(sin(t * 0.7 + i * 1.7))) * s
		var end := start + Vector2(sin(t * 0.5 + i) * 3.0 * s, length)
		draw_line(start, end, DARK, 12.0 * s)
		draw_line(start, end, MID, 8.0 * s)
		draw_circle(end, 8.0 * s, DARK)
		draw_circle(end, 5.6 * s, MID)
		draw_circle(end + Vector2(-2, -2) * s, 2.0 * s, GLOSS)


func _draw_blob(p: Vector2, r: Vector2, ph: float) -> void:
	# 外描边 → 主体 → 亮面 → 高光；统一用椭圆缩放，避免黑色圆盘。
	var m := maxf(r.x, r.y)
	draw_set_transform(p, sin(t + ph) * 0.04,
		Vector2((r.x + 3.0) / m, (r.y + 3.0) / m))
	draw_circle(Vector2.ZERO, m, DARK)
	draw_set_transform(p, 0.0, Vector2(r.x / m, r.y / m))
	draw_circle(Vector2.ZERO, m * 0.96, MID)
	draw_circle(Vector2(-m * 0.10, -m * 0.16), m * 0.50, LIGHT)
	draw_circle(Vector2(-m * 0.26, -m * 0.30), m * 0.20, GLOSS)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
