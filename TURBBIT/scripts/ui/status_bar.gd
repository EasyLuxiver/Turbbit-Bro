extends Control
## 失控条：使用制作人 sheets/失控条.png 拆出的「空槽 + 填充层」。
## 空槽保持金属/奶油外框；填充层是灰度遮罩，按角色状态色染色。
## 连续下降时边框会亮红；底部还有旧程序条的兜底。

var value := 0.0
var max_value := 100.0
var debt := 0.0
var fill_color := Color(0.45, 0.95, 1.0)

var _slot_tex: Texture2D
var _fill_tex: Texture2D
var _last_value := -1.0
var _drain_flash := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(112, 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot_tex = _load("res://art_source/ui/generated/imbalance_slot.png")
	_fill_tex = _load("res://art_source/ui/generated/imbalance_fill.png")
	set_process(true)


func _load(path: String) -> Texture2D:
	var tex := load(path) as Texture2D
	if tex != null:
		return tex
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return ImageTexture.create_from_image(img) if img != null else null


func set_state(v: float, d: float, color: Color) -> void:
	# 只在“变满”（走向失控）时闪一下；回落不闪。
	if _last_value >= 0.0 and v > _last_value + 0.15:
		_drain_flash = 0.45
	_last_value = v
	value = v
	debt = d
	fill_color = color
	queue_redraw()


func _process(delta: float) -> void:
	_drain_flash = maxf(_drain_flash - delta, 0.0)
	# 只在“快满/欠债/正在上涨”时才每帧重绘；平稳时不重绘。
	if _drain_flash > 0.0 or debt > 0.0 or value >= max_value * 0.7:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if _slot_tex != null and _fill_tex != null:
		_draw_art(w, h)
		return
	_draw_fallback(w, h)


func _draw_art(w: float, h: float) -> void:
	draw_texture_rect(_slot_tex, Rect2(0, 0, w, h), false,
		Color(1.0, 0.98, 0.92, 0.92))
	# 外框约 5% 厚度；填充只进内槽，不盖住金属边。
	var inner := Rect2(7.0, 3.5, w - 14.0, h - 7.0)
	if inner.size.x <= 1.0 or inner.size.y <= 1.0:
		return
	var frac := clampf(value / maxf(max_value, 1.0), 0.0, 1.0)
	if frac > 0.001:
		var fw := inner.size.x * frac
		var src_w := maxf(_fill_tex.get_width() * frac, 1.0)
		# 只占凹槽的中间一条细液面，上下都留出深色槽体。
		var fh := maxf(2.5, inner.size.y * 0.52)
		var fy := inner.position.y + (inner.size.y - fh) * 0.5
		draw_texture_rect_region(_fill_tex,
			Rect2(inner.position.x, fy, fw, fh),
			Rect2(0.0, 0.0, src_w, float(_fill_tex.get_height())),
			fill_color)
	# 欠债段：从右往左吃掉上限，红黑斜纹，读作“这块暂时没了”。
	if debt > 0.0:
		var dw := clampf(debt / maxf(max_value, 1.0), 0.0, 1.0) * inner.size.x
		if dw > 0.5:
			var r := Rect2(inner.end.x - dw, inner.position.y, dw, inner.size.y)
			draw_rect(r, Color(0.13, 0.05, 0.04, 0.72))
			var x := r.position.x - inner.size.y
			while x < r.end.x:
				var x0 := maxf(x, r.position.x)
				var x1 := minf(x + inner.size.y, r.end.x)
				if x1 > x0:
					draw_line(Vector2(x0, r.end.y), Vector2(x1, r.position.y),
						Color(1.0, 0.30, 0.22, 0.42), 1.4)
				x += 7.0
	# 方向标记：左侧空、右侧满，满格才是出事。
	# 70% 处一条固定刻度线，越过它才报警；右端一个恒定小三角，读作“危险在这一头”。
	var warn_x := inner.position.x + inner.size.x * 0.70
	draw_line(Vector2(warn_x, inner.position.y), Vector2(warn_x, inner.end.y),
		Color(0.90, 0.26, 0.18, 0.50), 1.2)
	var tip_x := w - 5.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(tip_x - 3.4, 1.4), Vector2(tip_x + 1.2, h * 0.5),
		Vector2(tip_x - 3.4, h - 1.4)]), Color(0.92, 0.30, 0.22, 0.80))
	var pulse := 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.009))
	if frac >= 0.70 or _drain_flash > 0.0:
		draw_line(Vector2(5.0, h - 1.2), Vector2(w - 5.0, h - 1.2),
			Color(1.0, 0.42, 0.22, 0.52 * pulse), 2.0)


func _draw_fallback(w: float, h: float) -> void:
	## 没有新贴图时的旧条：奶油纸底上的深棕槽 + 填充 + 右侧欠债段。
	draw_rect(Rect2(0, 0, w, h), Color(0.56, 0.44, 0.30, 1.0))
	draw_rect(Rect2(0, 0, w, h * 0.42), Color(1.0, 0.96, 0.86, 0.18))
	var m := maxf(max_value, 1.0)
	var fw := clampf(value / m, 0.0, 1.0) * w
	if fw > 0.5:
		draw_rect(Rect2(0, 0, fw, h), fill_color)
		var x := -h
		while x < fw:
			var x0 := maxf(x, 0.0)
			var y0 := x0 - x
			var x1 := minf(x + h, fw)
			var y1 := x1 - x
			if x1 > x0:
				draw_line(Vector2(x0, y0), Vector2(x1, y1),
					Color(1, 1, 1, 0.18), 2.0)
			x += 9.0
	if debt > 0.0:
		var dw := clampf(debt / m, 0.0, 1.0) * w
		draw_rect(Rect2(w - dw, 0, dw, h), Color(0.45, 0.10, 0.10, 0.95))
	draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0),
		Color(0.32, 0.22, 0.13, 0.9), false, 1.5)
