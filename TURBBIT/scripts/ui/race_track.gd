extends Control
## 顶部赛程：左端是玩家、右端是魔法师。progress 0..1 = 已通过的障碍比例。

var progress := 0.0
var caught := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := size.x
	var cy := size.y * 0.5
	var track := Rect2(0.0, cy - 4.0, w - 26.0, 8.0)
	draw_rect(track.grow(1.4), Color(0.06, 0.05, 0.04, 0.9))
	draw_rect(track, Color(0.16, 0.14, 0.12, 0.92))
	var fill_w := (w - 26.0) * clampf(progress, 0.0, 1.0)
	draw_rect(Rect2(track.position, Vector2(fill_w, track.size.y)),
		Color(1.0, 0.84, 0.36, 0.95))
	# 玩家标记：金色圆点 + 白心。
	var px := track.position.x + fill_w
	draw_circle(Vector2(px, cy), 8.0, Color(0.20, 0.12, 0.05, 0.95))
	draw_circle(Vector2(px, cy), 6.0, Color(1.0, 0.86, 0.40))
	draw_circle(Vector2(px - 1.5, cy - 1.5), 2.0, Color(1, 1, 1, 0.8))
	# 魔法师标记：紫色菱形。
	var wx := w - 11.0
	var pts := PackedVector2Array([
		Vector2(wx, cy - 9.0), Vector2(wx + 8.0, cy),
		Vector2(wx, cy + 9.0), Vector2(wx - 8.0, cy),
	])
	draw_colored_polygon(pts, Color(0.52, 0.22, 0.82, 0.95))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]),
		Color(1.0, 0.93, 0.70, 0.9), 1.5)
	if caught:
		draw_circle(Vector2(wx, cy), 13.0, Color(1.0, 0.86, 0.35, 0.22))
