extends Node2D
## 正片叠底：把乌龟下半身（以及兔子落水的那一截）压进水里。
## 上缘跟水线浪形走，向下和向两侧渐隐，不再是一块硬边长条。

var race: Node
var _acc := 0.0


func _ready() -> void:
	z_index = 39
	z_as_relative = false
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	material = m


func _process(delta: float) -> void:
	# 2026-12-01：水线浪很慢，30 Hz 重画足够，省一半重画开销。
	_acc += delta
	if _acc >= 1.0 / 30.0:
		_acc = 0.0
		queue_redraw()


func _draw() -> void:
	if race == null or race.turtle == null:
		return
	var cam_x: float = race.camera.position.x if race.camera != null \
		else race.turtle.position.x
	# 整片水：横跨屏幕，上缘跟浪线，向下到屏幕底。
	var half := 900.0
	var cx := cam_x
	var steps := 30
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var top_col := Color(0.72, 0.88, 0.96, 0.34)
	var bot_col := Color(0.74, 0.90, 0.97, 0.0)
	for i in steps + 1:
		var f := float(i) / float(steps)
		var x := cx - half + half * 2.0 * f
		var y: float = race.WATER_DRAW_Y - race._wave_offset(x, cam_x)
		pts.append(Vector2(x, y))
		cols.append(top_col)
	for i in range(steps, -1, -1):
		var f := float(i) / float(steps)
		var x := cx - half + half * 2.0 * f
		# 2026-11-26：原来只压到水线下方 420 px（=712），屏幕底 750 差一截没压到，
		# 底部会留一条没叠底的浅色横带。现在一直压到屏幕外。
		pts.append(Vector2(x, race.WATER_DRAW_Y + 620.0))
		cols.append(bot_col)
	draw_polygon(pts, cols)
