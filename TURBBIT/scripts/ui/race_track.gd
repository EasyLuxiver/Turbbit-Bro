extends Control
## 顶部赛程：用设置包的“音量条”当轨道；左端是兔子和乌龟叠着的头像（微微上下），
## 右端是魔法师。每通过一个障碍，进度平滑前移一点。

const BAR := preload("res://assets/menu/settings/bar.png")
const P_RABBIT := preload("res://art_source/ui/crops_v2/portrait_rabbit_round.png")
const P_TURTLE := preload("res://art_source/ui/crops_v2/portrait_turtle_round.png")

var progress := 0.0
var caught := false

var _shown := 0.0
var _nudge := 0.0
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if progress > _shown + 0.0005:
		_nudge = 7.0
	_shown = lerpf(_shown, clampf(progress, 0.0, 1.0),
		clampf(12.0 * delta, 0.0, 1.0))
	_nudge = maxf(_nudge - 26.0 * delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_texture_rect(BAR, Rect2(0.0, 0.0, w, h), false)
	# 已推进的部分：半透明暖色，不盖掉条本身的笔触。
	var pad := 10.0
	var fill_w := maxf(0.0, (w - pad - 26.0) * _shown)
	draw_rect(Rect2(pad, h * 0.5 - 4.0, fill_w, 8.0),
		Color(1.0, 0.84, 0.36, 0.30))
	# 玩家标记：兔子 + 乌龟头像叠着，微微上下。
	var x := pad + fill_w + _nudge
	var cy := h * 0.5
	var bob := sin(_t * 4.2) * 1.6
	draw_texture_rect(P_TURTLE, Rect2(x - 9.0, cy - 8.0 + 6.0 + bob, 20.0, 20.0), false)
	draw_texture_rect(P_RABBIT, Rect2(x - 12.0, cy - 12.0 + bob, 24.0, 24.0), false)
	# 魔法师：右端紫色菱形。
	var wx := w - 13.0
	var pts := PackedVector2Array([
		Vector2(wx, cy - 9.0), Vector2(wx + 8.0, cy),
		Vector2(wx, cy + 9.0), Vector2(wx - 8.0, cy),
	])
	draw_colored_polygon(pts, Color(0.52, 0.22, 0.82, 0.95))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]),
		Color(1.0, 0.93, 0.70, 0.9), 1.5)
	if caught:
		draw_circle(Vector2(wx, cy), 14.0, Color(1.0, 0.86, 0.35, 0.22))
