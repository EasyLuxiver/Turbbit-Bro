extends Control
## 三格图标状态：氧气=气泡，体力=拳头；支持部分填充与欠债变灰。
## 2026-11-21：图标改用制作人 sheets/气泡.png / 力气.png（抠白底），不再程序画。

var kind := "oxygen"
var value := 100.0
var max_value := 100.0
var debt := 0.0
var _last_value := -1.0
var _drain_flash := 0.0

var _tex_bubble: Texture2D
var _tex_fist: Texture2D


func _ready() -> void:
	custom_minimum_size = Vector2(78, 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
	_tex_bubble = _load("res://art_source/ui/generated/icon_bubble.png")
	_tex_fist = _load("res://art_source/ui/generated/icon_fist.png")


func _load(path: String) -> Texture2D:
	var tex := load(path) as Texture2D
	if tex != null:
		return tex
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return ImageTexture.create_from_image(img) if img != null else null


func set_state(v: float, d: float) -> void:
	if _last_value >= 0.0 and v < _last_value - 0.15:
		_drain_flash = 0.45
	_last_value = v
	value = v
	debt = d
	queue_redraw()


func _process(delta: float) -> void:
	_drain_flash = maxf(_drain_flash - delta, 0.0)
	if _drain_flash > 0.0 or debt > 0.0 or value <= max_value / 3.0:
		queue_redraw()


func _draw() -> void:
	var frac := clampf(value / maxf(max_value, 1.0), 0.0, 1.0)
	var debt_frac := clampf(debt / maxf(max_value, 1.0), 0.0, 1.0)
	var tex := _tex_bubble if kind == "oxygen" else _tex_fist
	var low := frac <= 0.3334 or _drain_flash > 0.0
	var pulse := 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.009))
	for i in 3:
		var c := Vector2(12.0 + i * 26.0, size.y * 0.5)
		var fill := clampf(frac * 3.0 - i, 0.0, 1.0)
		var owed := clampf(debt_frac * 3.0 - (2 - i), 0.0, 1.0)
		# 空槽底盘：即使资源空了，三格的位置也一直看得见。
		draw_circle(c, 10.5, Color(0.07, 0.06, 0.05, 0.55))
		draw_arc(c, 10.0, 0.0, TAU, 20, Color(0.08, 0.06, 0.04, 0.75), 1.6)
		if owed > 0.0:
			draw_arc(c, 10.0, PI * 0.15, PI * 0.85, 12,
				Color(1.0, 0.32, 0.22, 0.85), 2.2)
		if low and fill < 0.35:
			# 低量只用“空格的红色外圈”提示，不画硬方框。
			draw_arc(c, 10.2, 0.0, TAU, 22,
				Color(1.0, 0.34, 0.22, 0.62 * pulse), 2.0)
		if tex != null:
			# 空 = 淡；满 = 原色；欠债往冷灰里压。
			var tint := Color(1, 1, 1, 0.28 + 0.72 * fill)
			if owed > 0.0:
				tint = tint.lerp(Color(0.45, 0.47, 0.52, 0.95), owed)
			draw_texture_rect(tex, Rect2(c - Vector2(10, 10), Vector2(20, 20)),
				false, tint)
			continue
		# 兜底：没有图标时保留旧圆点。
		var base := Color(0.22, 0.24, 0.26, 0.95)
		var on := Color(0.45, 0.95, 1.0) if kind == "oxygen" else Color(1.0, 0.74, 0.54)
		var col := on.lerp(base, 1.0 - (0.35 + 0.65 * fill))
		if owed > 0.0:
			col = col.lerp(Color(0.42, 0.36, 0.34), owed)
		draw_circle(c, 8.0, Color(0.08, 0.12, 0.16, 0.9))
		draw_circle(c, 6.8, col)
	# 欠债：一条红色底边，配合暂停页的“欠债”说明；不再画硬方框。
	if debt > 0.0:
		draw_line(Vector2(3.0, size.y - 1.5), Vector2(size.x - 3.0, size.y - 1.5),
			Color(0.95, 0.28, 0.20, 0.80), 2.4)
