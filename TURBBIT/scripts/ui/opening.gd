extends Control
## 开场分镜（2026-11-20）：
## 黑缝上下打开 → 略停 → 镜头左移（海浪/浮标/海鸟/码头柱视差）
## → 停在起点 → 乌龟先跳进水里 → 兔子再跳上壳 → 两人上下晃一下 → 开局。
## 全部原生绘制，不引入素材。ESC / 左键跳过。

const LevelData = preload("res://scripts/systems/level_data.gd")

const T_OPEN := 0.90
const T_HOLD := 0.30
const T_PAN := 1.80
const T_SETTLE := 0.50
const T_TURTLE := 0.60
const T_RABBIT := 0.50
const T_BOB := 0.40
const T_OUT := 0.30
const TOTAL := T_OPEN + T_HOLD + T_PAN + T_SETTLE + T_TURTLE \
	+ T_RABBIT + T_BOB + T_OUT
const PAN_PX := 900.0

var race: Node
var _on_done := Callable()
var _t := 0.0
var _done := false
var _skip: Label
var _sky: Color
var _water: Color
var _deep: Color


func setup(r: Node, on_done: Callable = Callable()) -> void:
	race = r
	_on_done = on_done


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var z: Dictionary = LevelData.ZONES[0]
	_sky = z["sky"]
	_water = z["water"]
	_deep = z["deep"]
	_skip = Label.new()
	_skip.text = Locale.t("intro.skip")
	_skip.add_theme_font_size_override("font_size", 18)
	_skip.add_theme_color_override("font_color", Color(0.85, 0.94, 1.0))
	_skip.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_skip.add_theme_constant_override("shadow_offset_x", 2)
	_skip.add_theme_constant_override("shadow_offset_y", 2)
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_skip)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	var vp := size if size.x > 1.0 else get_viewport_rect().size
	_skip.size = Vector2(vp.x, 26)
	_skip.position = Vector2(0, vp.y - 36)
	_skip.modulate.a = 0.55 + 0.25 * absf(sin(_t * 2.0))
	queue_redraw()
	if _t >= TOTAL:
		_finish()


func _input(event: InputEvent) -> void:
	if _done:
		return
	var skip := false
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_ESCAPE:
		skip = true
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		skip = true
	if skip:
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	GameManager.intro_played = true
	if _on_done.is_valid():
		_on_done.call()
	elif race != null and race.has_method("on_opening_finished"):
		race.on_opening_finished()
	queue_free()


func _draw() -> void:
	var vp := size if size.x > 1.0 else get_viewport_rect().size
	var t := _t
	var open_p := clampf(t / T_OPEN, 0.0, 1.0)
	var e_open := 1.0 - pow(1.0 - open_p, 3.0)

	# 镜头左移：先停在起点右侧，再平移回起点。
	var pan_start := T_OPEN + T_HOLD
	var pan_p := clampf((t - pan_start) / T_PAN, 0.0, 1.0)
	var e_pan := pan_p * pan_p * (3.0 - 2.0 * pan_p)
	var cam := lerpf(PAN_PX, 0.0, e_pan)

	var horizon := 300.0
	# 天空 / 水 / 深海
	draw_rect(Rect2(0, 0, vp.x, horizon), _sky)
	draw_rect(Rect2(0, horizon, vp.x, 200.0), _water)
	draw_rect(Rect2(0, horizon + 200.0, vp.x, vp.y), _deep)
	# 云
	for i in 3:
		var cx := fmod(i * 420.0 - cam * 0.15 + 200.0, vp.x + 500.0) - 250.0
		draw_circle(Vector2(cx, 90 + i * 26), 34.0, Color(1, 1, 1, 0.16))

	# 远景浪（最慢）
	for i in 4:
		var y := horizon + 26.0 + i * 44.0
		var off := fmod(_t * (18.0 + i * 6.0) - cam * 0.25, 160.0)
		for k in int(vp.x / 160.0) + 2:
			draw_arc(Vector2(k * 160.0 + off, y), 34.0, PI, TAU, 16,
				Color(0.75, 0.95, 1.0, 0.18), 2.0)
	# 水线
	draw_line(Vector2(0, horizon), Vector2(vp.x, horizon),
		Color(0.8, 0.97, 1.0, 0.75), 3.0)

	# 中景：浮标 / 礁石 / 码头柱，参与左移
	var mid := -cam
	_draw_buoy(Vector2(vp.x * 0.72 + mid, horizon - 4.0))
	_draw_rock(Vector2(vp.x * 0.90 + mid * 1.15, horizon + 60.0))
	_draw_post(Vector2(vp.x * 0.55 + mid * 1.3, horizon))

	# 近景海鸟从左往右飞
	var bird_x := fmod(_t * 210.0, vp.x + 300.0) - 150.0
	_draw_bird(Vector2(bird_x, 120.0), _t)

	# 角色：平移结束才出现
	if t >= pan_start + T_PAN - 0.05:
		_draw_actors(vp, horizon)

	# 黑缝
	var half := vp.y * 0.5 * (1.0 - e_open)
	if half > 0.5:
		draw_rect(Rect2(0, 0, vp.x, half), Color(0.01, 0.02, 0.03))
		draw_rect(Rect2(0, vp.y - half, vp.x, half), Color(0.01, 0.02, 0.03))


func _draw_actors(vp: Vector2, horizon: float) -> void:
	var t := _t
	var pan_end := T_OPEN + T_HOLD + T_PAN
	var settle := pan_end + T_SETTLE
	var turtle_t0 := settle
	var rabbit_t0 := settle + T_TURTLE
	var bob_t0 := rabbit_t0 + T_RABBIT
	var shell_x := vp.x * 0.46
	var shore_x := shell_x - 120.0
	var water_y := horizon + 26.0
	# 兔子起跳的码头：给“岸”一个可见的落点，不然它会像浮在空中。
	var dock_x := shell_x - 330.0
	var dock_w := 260.0
	_draw_small_dock(dock_x, horizon, dock_w)
	var shell_y := water_y
	var turtle_in_water := t >= turtle_t0
	var shell_dip := 0.0

	# 乌龟先跳入水
	if t >= turtle_t0:
		var p := clampf((t - turtle_t0) / T_TURTLE, 0.0, 1.0)
		var e := p * p * (3.0 - 2.0 * p)
		var tx := lerpf(shore_x - 40.0, shell_x, e)
		var ty := lerpf(horizon - 6.0, water_y,
			clampf(p * 1.25, 0.0, 1.0)) - sin(p * PI) * 70.0
		shell_x = tx
		shell_y = ty
		if p >= 1.0:
			_draw_splash(Vector2(shell_x, water_y), t - (turtle_t0 + T_TURTLE))

	# 兔子从岸上跳到壳上
	var rabbit_x := shore_x - 96.0
	var rabbit_y := horizon - 25.0
	var rabbit_on_shell := false
	if t >= rabbit_t0:
		var p := clampf((t - rabbit_t0) / T_RABBIT, 0.0, 1.0)
		var e := p * p * (3.0 - 2.0 * p)
		rabbit_x = lerpf(shore_x - 96.0, shell_x, e)
		rabbit_y = lerpf(horizon - 25.0, shell_y - 20.0, e) \
			- sin(p * PI) * 56.0
		if p >= 1.0:
			rabbit_on_shell = true
			shell_dip = 8.0 * (1.0 - clampf((t - (rabbit_t0 + T_RABBIT)) / 0.18, 0.0, 1.0))

	# 上下晃一下
	var bob := 0.0
	if t >= bob_t0:
		var p := clampf((t - bob_t0) / T_BOB, 0.0, 1.0)
		bob = -sin(p * PI) * 12.0

	# 接触阴影：先画影子，再画角色；影子锁在脚底/壳底，不跟身体中心。
	var turtle_ground := horizon - 10.0
	var turtle_lift := maxf(0.0, turtle_ground - (shell_y + 30.0))
	if turtle_in_water and shell_y >= water_y - 2.0:
		_draw_water_ring(Vector2(shell_x, water_y), 48.0, 0.22,
			t - (turtle_t0 + T_TURTLE))
	else:
		_draw_actor_shadow(Vector2(shell_x, turtle_ground), 58.0, 0.22,
			turtle_lift)
	var rabbit_ground := horizon - 6.0
	if rabbit_x > dock_x + dock_w:
		rabbit_ground = water_y
	if rabbit_on_shell:
		rabbit_ground = shell_y - 2.0
	var rabbit_foot := rabbit_y + 19.0
	var rabbit_lift := maxf(0.0, rabbit_ground - rabbit_foot)
	_draw_actor_shadow(Vector2(rabbit_x, rabbit_ground), 34.0, 0.20,
		rabbit_lift)

	# 乌龟（壳 + 头），没有入水前沿岸准备
	_draw_turtle(Vector2(shell_x, shell_y + shell_dip + bob))
	if t < turtle_t0:
		# 准备姿势：箭头提示
		draw_string(ThemeDB.fallback_font,
			Vector2(shell_x - 30, shell_y - 52), "→",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.9, 0.4, 0.8))
	# 兔子
	if t < rabbit_t0:
		_draw_rabbit(Vector2(rabbit_x, rabbit_y))
	elif not rabbit_on_shell:
		_draw_rabbit(Vector2(rabbit_x, rabbit_y))
	else:
		_draw_rabbit(Vector2(shell_x, shell_y + shell_dip + bob - 20.0))


## 开场小木桥：260 px 宽，桥面 12 px，4 根桩；和 背景.png 的暖木色同族。
func _draw_small_dock(x: float, horizon: float, w: float) -> void:
	# 桥在水面上的软影，先铺在底下。
	draw_set_transform(Vector2(x + w * 0.5, horizon + 10.0), 0.0,
		Vector2(1.0, 0.20))
	draw_circle(Vector2.ZERO, w * 0.48, Color(0.02, 0.08, 0.10, 0.20))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 桥面：亮顶 + 中段 + 暗底，读作有厚度的一块木板。
	draw_rect(Rect2(x, horizon - 12.0, w, 10.0), Color(0.72, 0.56, 0.36))
	draw_rect(Rect2(x, horizon - 12.0, w, 3.0), Color(0.84, 0.67, 0.44))
	draw_rect(Rect2(x, horizon - 2.0, w, 8.0), Color(0.48, 0.35, 0.22))
	draw_rect(Rect2(x, horizon + 6.0, w, 3.0), Color(0.28, 0.20, 0.13))
	# 板缝和木纹。
	for i in int(w / 24.0):
		var px := x + 12.0 + i * 24.0
		draw_line(Vector2(px, horizon - 1.0), Vector2(px, horizon + 6.0),
			Color(0.30, 0.21, 0.13, 0.75), 2.0)
	for i in 3:
		draw_line(Vector2(x + 6.0, horizon - 9.0 + i * 3.0),
			Vector2(x + w - 6.0, horizon - 9.0 + i * 3.0),
			Color(0.62, 0.46, 0.29, 0.45), 1.0)
	# 4 根桩：水上暖木，水下压暗；水线处一点青苔。
	for i in 4:
		var px := x + 18.0 + i * 62.0
		draw_rect(Rect2(px, horizon + 6.0, 9.0, 24.0), Color(0.46, 0.34, 0.22))
		draw_rect(Rect2(px, horizon + 30.0, 9.0, 22.0), Color(0.22, 0.30, 0.29))
		draw_line(Vector2(px + 2.0, horizon + 8.0),
			Vector2(px + 2.0, horizon + 48.0),
			Color(0.30, 0.22, 0.14, 0.6), 1.0)
		for k in 2:
			draw_circle(Vector2(px + 1.0 + k * 5.0, horizon + 30.0),
				3.0, Color(0.28, 0.42, 0.22, 0.85))
		# 水下倒影。
		draw_rect(Rect2(px, horizon + 52.0, 9.0, 10.0),
			Color(0.16, 0.24, 0.24, 0.18))


## 角色接触阴影：宽度随离地高度缩小、变淡；不是固定圆盘。
func _draw_actor_shadow(pos: Vector2, w: float, alpha: float,
		lift: float) -> void:
	var k := clampf(1.0 - lift / 180.0, 0.35, 1.0)
	draw_set_transform(pos, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, w * 0.58 * k,
		Color(0.02, 0.06, 0.08, alpha * 0.10))
	draw_circle(Vector2.ZERO, w * 0.46 * k,
		Color(0.02, 0.06, 0.08, alpha * k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 乌龟入水后的接触：水线暗影 + 一圈扩散涟漪，而不是硬椭圆。
func _draw_water_ring(pos: Vector2, w: float, alpha: float,
		age: float) -> void:
	var k := clampf(age / 0.9, 0.0, 1.0)
	draw_set_transform(pos, 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, w * 0.42,
		Color(0.02, 0.12, 0.16, alpha * 0.55))
	draw_arc(Vector2.ZERO, w * 0.40 + k * 26.0, 0.0, TAU, 28,
		Color(0.86, 0.97, 1.0, alpha * (1.0 - k)), 3.0)
	draw_arc(Vector2.ZERO, w * 0.30 + k * 14.0, 0.0, TAU, 24,
		Color(0.86, 0.97, 1.0, alpha * 0.55 * (1.0 - k)), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_turtle(c: Vector2) -> void:
	var shell := Color(0.35, 0.68, 0.36)
	var dark := Color(0.20, 0.42, 0.24)
	var head := Color(0.55, 0.80, 0.40)
	draw_circle(c, 30.0, shell)
	draw_arc(c, 20.0, 0, TAU, 24, dark, 3.0)
	draw_circle(c + Vector2(30, -4), 12.0, head)
	draw_circle(c + Vector2(34, -7), 2.2, Color(0.1, 0.16, 0.12))


func _draw_rabbit(c: Vector2) -> void:
	var fur := Color(0.96, 0.94, 0.88)
	var line := Color(0.15, 0.18, 0.22, 0.9)
	draw_circle(c + Vector2(0, 4), 15.0, fur)
	draw_line(c + Vector2(-7, -6), c + Vector2(-10, -28), fur, 6.0)
	draw_line(c + Vector2(7, -6), c + Vector2(10, -28), fur, 6.0)
	draw_circle(c + Vector2(-5, 3), 2.4, line)
	draw_circle(c + Vector2(5, 3), 2.4, line)


func _draw_splash(c: Vector2, age: float) -> void:
	var p := clampf(age / 0.45, 0.0, 1.0)
	if p >= 1.0:
		return
	for i in 6:
		var a := -PI * 0.15 - i * 0.22
		var d := 10.0 + p * 46.0
		draw_circle(c + Vector2(cos(a), sin(a)) * d, 3.5 * (1.0 - p),
			Color(0.85, 0.97, 1.0, 0.8 * (1.0 - p)))


func _draw_buoy(c: Vector2) -> void:
	draw_line(c, c + Vector2(0, 150), Color(0.33, 0.28, 0.21, 0.8), 3.0)
	draw_circle(c, 16.0, Color(0.85, 0.32, 0.28))
	draw_circle(c, 9.0, Color(0.95, 0.95, 0.92))
	draw_line(c + Vector2(0, -24), c + Vector2(0, -8), Color(0.2, 0.2, 0.2), 3.0)


func _draw_rock(c: Vector2) -> void:
	draw_rect(Rect2(c - Vector2(46, 0), Vector2(92, 46)), Color(0.31, 0.30, 0.29))
	draw_circle(c + Vector2(-14, 0), 22.0, Color(0.38, 0.36, 0.34))
	draw_circle(c + Vector2(16, 2), 18.0, Color(0.35, 0.33, 0.31))


func _draw_post(c: Vector2) -> void:
	draw_rect(Rect2(c + Vector2(-6, -110), Vector2(12, 110)), Color(0.34, 0.28, 0.2))
	draw_rect(Rect2(c + Vector2(-20, -118), Vector2(40, 10)), Color(0.42, 0.34, 0.24))


func _draw_bird(c: Vector2, t: float) -> void:
	var flap := sin(t * 9.0) * 6.0
	draw_line(c + Vector2(-10, 0), c + Vector2(0, -flap), Color(0.2, 0.25, 0.3), 3.0)
	draw_line(c + Vector2(0, -flap), c + Vector2(10, 0), Color(0.2, 0.25, 0.3), 3.0)
