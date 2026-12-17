extends Control
## 当前操控指示：被控角色头顶一个向下的小三角，缓慢上下浮动。
##
## 为什么要有：玩家反馈“换个角色几乎看不出来”，而 HUD 卡片在屏幕上方，
## 眼睛在角色身上时根本不会去看那一角。这里只做方位提示，不参与任何判定，
## 也不改控制权——谁被控完全由 GameManager.current_control 决定。
##
## 挂法：与 ShiftFX 同一个 CanvasLayer（layer 1，HUD 之下），由正式 Race 创建。

const COLOR_TRI := Color(1.0, 0.84, 0.30, 0.95)
const COLOR_EDGE := Color(0.32, 0.20, 0.05, 0.55)

## 兔子骑在壳上，箭头要再高一点才不压住它的耳朵；乌龟贴壳顶。
const OFFSET_RABBIT := -58.0
const OFFSET_TURTLE := -30.0

var race: Node = null

var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if race == null or not is_instance_valid(race):
		return
	var who := "rabbit"
	if typeof(GameManager) != TYPE_NIL and GameManager.current_control != "":
		who = String(GameManager.current_control)
	var body = race.rabbit if who == "rabbit" else race.turtle
	if body == null or not is_instance_valid(body):
		return
	var dy := OFFSET_RABBIT if who == "rabbit" else OFFSET_TURTLE
	var xform := get_viewport().get_canvas_transform()
	var p: Vector2 = xform * (body.position + Vector2(0.0, dy))
	# 呼吸式浮动：幅度 3 px，周期约 1.5 s，读作“指着他的”。
	var bob := sin(_t * 4.2) * 3.0
	var cx := p.x
	var cy := p.y + bob
	var half := 7.0
	var pts := PackedVector2Array([
		Vector2(cx - half, cy - 9.0),
		Vector2(cx + half, cy - 9.0),
		Vector2(cx, cy),
	])
	draw_colored_polygon(pts, COLOR_TRI)
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]),
		COLOR_EDGE, 1.4)