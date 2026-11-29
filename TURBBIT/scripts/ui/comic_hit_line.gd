extends Control
## 连环画第三格的“越说越大”特效行：逐字出现、字号递增、轻微抖动。
## 由 opening_comic 驱动 progress（0..1），自己按字符画，不走 Label。
var text := ""
var progress := 0.0
var font: Font
var base_size := 24.0
var growth := 1.5
var jitter := 1.6
var ink := Color(0.20, 0.13, 0.08)


func _draw() -> void:
	if font == null or text == "" or progress <= 0.0:
		return
	var n := int(ceil(clampf(progress, 0.0, 1.0) * float(text.length())))
	if n <= 0:
		return
	var sizes: Array = []
	var total := 0.0
	for i in text.length():
		var s := int(round(base_size + growth * float(i)))
		sizes.append(s)
		total += font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var x := (size.x - total) * 0.5
	var t := Time.get_ticks_msec() * 0.001
	for i in n:
		var ch := text[i]
		var s := int(sizes[i])
		var jx := sin(t * 27.0 + float(i) * 1.7) * jitter
		var jy := cos(t * 31.0 + float(i) * 2.3) * jitter
		var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
		draw_char(font, Vector2(x + jx, size.y * 0.55 + jy + float(s) * 0.35),
			ch, s, ink)
		x += w
