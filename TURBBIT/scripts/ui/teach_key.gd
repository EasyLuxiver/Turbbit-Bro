extends Node2D
## 教学键提示（2026-11-26 制作人定稿）：开始跑的时候，在角色旁边一次性显示
## 五条——按 ↑ 起跳 / 按 ↓ 蹲下 / 按 ↑ 跃起 / 按 ↓ 下潜 / 按 SHIFT 切换。
##
## 为什么贴角色而不是贴障碍：
##   按键是“我现在要按什么”，主体是角色；障碍只是“为什么按”。
##   五条一起给、一局给一次，不再按障碍换成单条。
##
## 只做表现：不读输入、不改判定。文字走 Locale。

const Z_INDEX := 43
const SHOW_TIME := 9.0
const FADE_IN := 0.35
const FADE_OUT := 0.55

## 五行：id → Locale 文案；tint 决定这一行用谁的颜色。
const ROWS := [
	{"id": "teach.jump", "tint": "rabbit"},
	{"id": "teach.crouch", "tint": "rabbit"},
	{"id": "teach.leap", "tint": "turtle"},
	{"id": "teach.dive", "tint": "turtle"},
	{"id": "teach.swap", "tint": "both"},
]

const COL_RABBIT := Color(1.0, 0.87, 0.55)
const COL_TURTLE := Color(0.66, 0.93, 1.0)
const COL_BOTH := Color(1.0, 0.96, 0.84)

var race: Node
var _shown := false
var _t := 0.0
var _total := SHOW_TIME


func _ready() -> void:
	z_index = Z_INDEX
	z_as_relative = false


## 一次性显示全部五条。
func show_all(seconds: float = SHOW_TIME) -> void:
	_shown = true
	_t = 0.0
	_total = maxf(seconds, 1.0)
	queue_redraw()


func clear() -> void:
	_shown = false
	queue_redraw()


func _process(delta: float) -> void:
	if not _shown:
		return
	_t += delta
	if _t >= _total:
		_shown = false
	queue_redraw()


func _draw() -> void:
	if not _shown or race == null or race.rabbit == null or race.turtle == null:
		return
	var font: Font = Locale.heading_font if Locale.heading_font != null \
		else ThemeDB.fallback_font
	if font == null:
		return
	var a := 1.0
	if _t < FADE_IN:
		a = _t / FADE_IN
	elif _total - _t < FADE_OUT:
		a = clampf((_total - _t) / FADE_OUT, 0.0, 1.0)
	if a <= 0.001:
		return
	var pulse := 1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.005)
	# 两个角色都加一圈高亮：这一屏同时讲了两个人的键。
	_ring(race.rabbit.position + Vector2(0.0, -8.0), 58.0, 72.0, 0.7 * a * pulse)
	_ring(race.turtle.position, 104.0, 66.0, 0.7 * a * pulse)
	# 面板：贴在兔子左后方，整块在角色旁边。
	var fs := 28
	var line_h := 40.0
	var pad_x := 18.0
	var pad_y := 14.0
	var w := 0.0
	var texts: Array[String] = []
	for r in ROWS:
		var s := Locale.t(String(r["id"]))
		texts.append(s)
		w = maxf(w, font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	w += pad_x * 2.0
	var h := line_h * float(ROWS.size()) + pad_y * 2.0
	var origin: Vector2 = race.rabbit.position + Vector2(-w - 120.0, -h * 0.5 - 30.0)
	# 不让面板跑到屏幕外：镜头中心在乌龟右前方 300 px，这里留 900 的安全边。
	var cam_x: float = race.turtle.position.x + 300.0
	origin.x = maxf(origin.x, cam_x - 900.0)
	# 2026-11-26（制作人）：五条一起显示之后不需要边框，只留字。
	for i in ROWS.size():
		var txt := texts[i]
		var tint: String = String(ROWS[i]["tint"])
		var col: Color = COL_RABBIT if tint == "rabbit" \
			else COL_TURTLE if tint == "turtle" else COL_BOTH
		col.a = a
		var p: Vector2 = origin + Vector2(pad_x, pad_y + line_h * (float(i) + 0.72))
		draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(0.02, 0.012, 0.006, 0.92 * a))
		draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	# 一条短引线连到兔子，说明这块是“你们的操作”。
	var from: Vector2 = origin + Vector2(w, h * 0.5)
	draw_line(from, race.rabbit.position + Vector2(-38.0, -18.0),
		Color(1.0, 0.94, 0.78, 0.5 * a), 2.0)


## 角色周身高亮：软光 + 两圈描边，按身体形状压扁。
func _ring(c: Vector2, rx: float, ry: float, a: float) -> void:
	draw_set_transform(c, 0.0, Vector2(1.0, ry / rx))
	draw_circle(Vector2.ZERO, rx, Color(1.0, 0.94, 0.78, 0.09 * a))
	for i in 2:
		draw_arc(Vector2.ZERO, rx + float(i) * 7.0, 0.0, TAU, 44,
			Color(1.0, 0.94, 0.78, (0.60 - 0.26 * float(i)) * a), 3.2 - float(i) * 1.2)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
