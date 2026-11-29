extends Control
## HUD 里的兔子/乌龟小头像。
## 2026-11-21：头像改用制作人 UI 参考图里裁出的圆形肖像（棕描边圆框）；
## 鲨鱼没有对应裁切，保留原生绘制。

var role := "rabbit":
	set(value):
		role = value
		queue_redraw()

## 当前操控的角色：头像外面一圈浅金发光，不再用文字写名字。
var controlled := false:
	set(value):
		if controlled == value:
			return
		controlled = value
		queue_redraw()

var _tex_rabbit: Texture2D
var _tex_turtle: Texture2D
var _tex_shell: Texture2D


func _ready() -> void:
	custom_minimum_size = Vector2(36, 36)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 制作人 2026-11-24 的头像包：兔头（头巾）/ 龟头（壳背），手绘粗描边。
	_tex_rabbit = _load_round("res://art_source/ui/avatars_1124/avatar_rabbit.png")
	_tex_turtle = _load_round("res://art_source/ui/avatars_1124/avatar_turtle.png")
	# 龟壳说话时用龟壳头像（制作人 2026-11-23）。
	_tex_shell = _load_round("res://art_source/ui/avatars_1124/avatar_turtle.png")


func _load_round(path: String) -> Texture2D:
	var tex := load(path) as Texture2D
	if tex != null:
		return tex
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return ImageTexture.create_from_image(img) if img != null else null


func _draw() -> void:
	var s := minf(size.x, size.y)
	if controlled:
		# 不画金圈：头像后面柔光 + 右上角一个小三角，说明当前操控。
		var c0 := size * 0.5
		draw_circle(c0, s * 0.64, Color(1.0, 0.84, 0.40, 0.10))
		draw_circle(c0, s * 0.56, Color(1.0, 0.88, 0.50, 0.14))
		draw_circle(c0, s * 0.49, Color(1.0, 0.93, 0.62, 0.16))
		var tri := PackedVector2Array([
			Vector2(size.x - 1.0, 2.0), Vector2(size.x - 8.0, 7.0),
			Vector2(size.x - 1.0, 12.0),
		])
		draw_colored_polygon(tri, Color(1.0, 0.84, 0.38, 0.95))
	var tex: Texture2D = null
	if role == "rabbit":
		tex = _tex_rabbit
	elif role == "turtle":
		tex = _tex_turtle
	elif role == "shell":
		# 2026-11-29（制作人）：龟壳说话一律用兔子头像（和开场/结算页一致），
		# 不再拿乌龟头像表示“龟壳”这个词。
		tex = _tex_rabbit
	if tex != null:
		# 龟壳图是 139x85 的横图，按比例放进方框，不拉扁。
		var s2 := minf(size.x, size.y)
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		var fit := minf(s2 / tw, s2 / th)
		var rw := tw * fit
		var rh := th * fit
		var r := Rect2((size.x - rw) * 0.5, (size.y - rh) * 0.5, rw, rh)
		draw_texture_rect(tex, r, false)
		return
	var c := size * 0.5
	if role == "rabbit":
		var fur := Color(0.96, 0.94, 0.88)
		var line := Color(0.15, 0.18, 0.22, 0.85)
		draw_circle(c + Vector2(0, 5), 11.0, fur)
		draw_line(c + Vector2(-6, -2), c + Vector2(-9, -18), fur, 5.0)
		draw_line(c + Vector2(6, -2), c + Vector2(9, -18), fur, 5.0)
		draw_circle(c + Vector2(-4, 4), 2.0, line)
		draw_circle(c + Vector2(4, 4), 2.0, line)
		draw_circle(c + Vector2(0, 10), 1.6, Color(0.9, 0.55, 0.55))
	elif role == "turtle":
		var shell := Color(0.35, 0.68, 0.36)
		var shell_dark := Color(0.20, 0.42, 0.24)
		var head := Color(0.55, 0.80, 0.40)
		var line := Color(0.10, 0.18, 0.12, 0.9)
		draw_circle(c + Vector2(-3, 5), 12.0, shell)
		draw_arc(c + Vector2(-3, 5), 8.0, 0, TAU, 18, shell_dark, 2.0)
		draw_circle(c + Vector2(11, 2), 6.5, head)
		draw_circle(c + Vector2(13, 0), 1.8, line)
	else:
		# 鲨鱼：侧身剪影，红身白腹，带背鳍和尾鳍。
		var body := Color(0.96, 0.30, 0.26)
		var belly := Color(1.0, 0.86, 0.80)
		var dark := Color(0.12, 0.06, 0.06)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-11, 0), c + Vector2(-4, -5), c + Vector2(5, -4),
			c + Vector2(11, 0), c + Vector2(5, 4), c + Vector2(-4, 5),
		]), body)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-2, -4), c + Vector2(1, -11), c + Vector2(5, -4),
		]), body)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-11, 0), c + Vector2(-17, -7), c + Vector2(-14, 0),
			c + Vector2(-17, 7),
		]), body)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-7, 2), c + Vector2(0, 4), c + Vector2(7, 2),
			c + Vector2(0, 1),
		]), belly)
		draw_circle(c + Vector2(7, -1.5), 1.4, dark)
