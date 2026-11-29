extends Node2D
## 动作特效层（2026-11-26，制作人看过试片后定案）。
## 只做表现：不读不改任何判定、不碰角色状态。
## 代码画的五种：吃饭团 / 兔子起跳 / 兔子落地 / SHIFT 换人 / 气泡上浮。
## 另有三张浪花图（制作人给的 sheets/浪花1|2）：入水 / 下水 / 出水。
## 冲刺的水花尾浪制作人 2026-11-26 决定不要了，不实现；
## 按 E 吃下的加速只做位移，不做视觉。
##
## 用法：race 里 `bro_fx.play("rice_eat", 世界坐标[, 缩放])`；
## 起跳/落地由本层自己按 rabbit 的腾空状态检测，换人接 GameManager.shift_shocked。

const DUR := {
	"rice_eat": 0.45,
	"jump_dust": 0.35,
	"land_dust": 0.40,
	"swap_poof": 0.30,
	"bubbles": 0.80,
	# 吃下饭团的两种粒子小特效：兔子（跳更高）/ 乌龟（下潜更快）。
	"rice_jump": 0.60,
	"rice_dive": 0.60,
	# 制作人 2026-11-26 给的两张浪花：兔子入水 / 乌龟下水 / 乌龟出水。
	"splash_in": 0.62,
	"splash_dive": 0.50,
	"splash_out": 0.72,
}

## 浪花贴图由 tools/water_splash_prep.py 从 sheets/浪花1|2.png 裁出（已镜像）。
const SPLASH_TEX := {
	"splash_in": "res://assets/art/water/splash_2.png",
	"splash_dive": "res://assets/art/water/splash_2.png",
	"splash_out": "res://assets/art/water/splash_1.png",
}

var race: Node
var _fx: Array = []          # [{kind, pos, t, total, scl}]
var _prev_airborne := false
var _swap_cooldown := 0.0
var _splash_tex := {}


func _ready() -> void:
	z_index = 44
	z_as_relative = false
	for k in SPLASH_TEX.keys():
		_splash_tex[k] = _load_tex(String(SPLASH_TEX[k]))
	if not GameManager.shift_shocked.is_connected(_on_shift):
		GameManager.shift_shocked.connect(_on_shift)


## 和 race 的 _art_texture 同一套：先吃已导入的 .ctex，没有就直接解 PNG。
func _load_tex(path: String) -> Texture2D:
	var tex := load(path) as Texture2D
	if tex != null:
		return tex
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return ImageTexture.create_from_image(img) if img != null else null


func play(kind: String, pos: Vector2, scl: float = 1.0) -> void:
	if not DUR.has(kind):
		return
	_fx.append({"kind": kind, "pos": pos, "t": 0.0,
		"total": float(DUR[kind]), "scl": scl})


func _on_shift(_from: String, _to: String) -> void:
	if _swap_cooldown > 0.0 or race == null:
		return
	_swap_cooldown = 0.25
	var p := Vector2.ZERO
	if race.cutout_rig != null and race.cutout_rig.bones.has("r_torso"):
		p = race.cutout_rig.bones["r_torso"].global_position
	elif race.rabbit != null:
		p = race.rabbit.position
	play("swap_poof", p)


func _process(delta: float) -> void:
	_swap_cooldown = maxf(_swap_cooldown - delta, 0.0)
	if race == null:
		return
	# 起跳 / 落地：只看腾空状态的边沿，覆盖所有跳跃分支，不用逐个接
	var air: bool = race.rabbit != null and race.rabbit.is_airborne()
	if air and not _prev_airborne:
		play("jump_dust", race.rabbit.position + Vector2(0.0, 34.0))
	elif _prev_airborne and not air:
		play("land_dust", race.rabbit.position + Vector2(0.0, 34.0))
	_prev_airborne = air
	for e in _fx:
		e["t"] = float(e["t"]) + delta
	var had := not _fx.is_empty()
	_fx = _fx.filter(func(e): return float(e["t"]) < float(e["total"]))
	# 最后一个特效消失的这一帧也要重画一次，否则上一帧的图会留在屏幕上。
	if not _fx.is_empty() or had:
		queue_redraw()


func _draw() -> void:
	for e in _fx:
		var t: float = clampf(float(e["t"]) / float(e["total"]), 0.0, 1.0)
		match String(e["kind"]):
			"rice_eat":
				_draw_rice_eat(t, e["pos"])
			"jump_dust":
				_draw_jump_dust(t, e["pos"])
			"land_dust":
				_draw_land_dust(t, e["pos"])
			"swap_poof":
				_draw_swap_poof(t, e["pos"])
			"bubbles":
				_draw_bubbles(t, e["pos"])
			"rice_jump":
				_draw_rice_jump(t, e["pos"])
			"rice_dive":
				_draw_rice_dive(t, e["pos"])
			"splash_in", "splash_dive", "splash_out":
				_draw_splash(String(e["kind"]), t, e["pos"], float(e.get("scl", 1.0)))


func _star(p: Vector2, r: float, col: Color) -> void:
	if r <= 0.5:
		return
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * float(i) / 8.0
		var rr := r if i % 2 == 0 else r * 0.42
		pts.append(p + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)


func _draw_rice_eat(t: float, c: Vector2) -> void:
	if t < 0.20:
		var q := t / 0.20
		draw_circle(c, 24.0 * (1.0 - q) + 6.0, Color(1, 1, 1, 0.85 * (1.0 - q)))
	var k := clampf((t - 0.10) / 0.90, 0.0, 1.0)
	if t <= 0.10:
		return
	for i in 4:
		var a := TAU * float(i) / 4.0 + 0.6
		var p := c + Vector2(cos(a), sin(a)) * (10.0 + 42.0 * k)
		_star(p, 9.0 * (1.0 - k), Color(1, 0.95, 0.55, 1.0 - k))


func _draw_jump_dust(t: float, c: Vector2) -> void:
	for i in 3:
		var k := clampf(t * 1.7 - float(i) * 0.16, 0.0, 1.0)
		if k <= 0.0 or k >= 1.0:
			continue
		var p := c + Vector2(-16.0 + float(i) * 16.0, 8.0 * k)
		draw_circle(p, 5.0 + 8.0 * k, Color(0.86, 0.89, 0.92, 0.55 * (1.0 - k)))


func _draw_land_dust(t: float, c: Vector2) -> void:
	var k := clampf(t / 0.8, 0.0, 1.0)
	var rx := 12.0 + 38.0 * k
	draw_set_transform(c, 0.0, Vector2(1.0, 0.34))
	draw_arc(Vector2.ZERO, rx, 0.0, TAU, 26,
		Color(0.82, 0.86, 0.9, 0.6 * (1.0 - k)), 4.0 * (1.0 - k) + 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 5:
		var a := PI + PI * float(i) / 4.0
		var p := c + Vector2(cos(a), sin(a) * 0.34) * (12.0 + 36.0 * k)
		draw_circle(p, 4.0 * (1.0 - k), Color(0.86, 0.89, 0.92, 0.5 * (1.0 - k)))


func _draw_swap_poof(t: float, c: Vector2) -> void:
	var k := clampf(t, 0.0, 1.0)
	draw_arc(c, 12.0 + 24.0 * k, 0.0, TAU, 22,
		Color(1, 1, 1, 0.8 * (1.0 - k)), 3.0)
	for i in 4:
		var a := TAU * float(i) / 4.0 + 0.78
		var p := c + Vector2(cos(a), sin(a)) * (10.0 + 22.0 * k)
		draw_circle(p, 6.0 * (1.0 - k), Color(1, 1, 1, 0.7 * (1.0 - k)))


## 和氧气泡同一套画法：淡色圆 + 白描边 + 左上高光，只按大小调。
func _bubble(p: Vector2, r: float, a: float) -> void:
	var tm := Time.get_ticks_msec() * 0.006
	var pulse := 0.9 + 0.1 * absf(sin(tm * 2.2 + p.x * 0.05))
	draw_circle(p, r, Color(0.86, 0.97, 1.0, 0.30 * a * pulse))
	draw_arc(p, r, 0.0, TAU, 20, Color(0.92, 0.99, 1.0, 0.75 * a * pulse), 1.8)
	draw_circle(p + Vector2(-r * 0.34, -r * 0.34), r * 0.30,
		Color(1, 1, 1, 0.65 * a * pulse))


func _draw_bubbles(t: float, c: Vector2) -> void:
	for i in 5:
		var k := fmod(t + float(i) * 0.16, 1.0)
		var p := c + Vector2(-22.0 + float(i) * 11.0 + sin(k * TAU + float(i)) * 4.0,
			-8.0 - 62.0 * k)
		_bubble(p, 5.0 + float(i % 3) * 2.4, 1.0 - k * 0.55)


## 浪花：贴图底边压在水线上，0.2 的时长里张开，过半后淡出。
## pos 给的就是“水面接触点”，所以三类水花都传水线坐标，不传角色坐标。
func _draw_splash(kind: String, t: float, pos: Vector2, scl: float) -> void:
	var tex: Texture2D = _splash_tex.get(kind)
	if tex == null:
		return
	var grow := 0.72 + 0.34 * clampf(t / 0.22, 0.0, 1.0)
	var s := scl * grow
	var w := tex.get_width() * s
	var h := tex.get_height() * s
	var lift := -6.0 * sin(t * PI)
	var a := 1.0 - smoothstep(0.50, 1.0, t)
	draw_texture_rect(tex,
		Rect2(pos.x - w * 0.5, pos.y - h * 0.86 + lift, w, h), false,
		Color(1, 1, 1, a))


## 兔子吃到饭团：金色小星 + 向上散的白点，读作“腿更有劲了”。
func _draw_rice_jump(t: float, c: Vector2) -> void:
	var fade := 1.0 - smoothstep(0.55, 1.0, t)
	for i in 6:
		var a := -PI * 0.5 + (float(i) - 2.5) * 0.32
		var d := (14.0 + 40.0 * t) * (0.7 + 0.3 * float(i % 3))
		var p := c + Vector2(cos(a), sin(a)) * d + Vector2(0.0, -26.0 * t)
		_star(p, 5.0 * fade, Color(1.0, 0.92, 0.55, 0.95 * fade))
	for i in 5:
		var k := fmod(t * 1.6 + float(i) * 0.2, 1.0)
		draw_circle(c + Vector2(-14.0 + float(i) * 7.0, -10.0 - 52.0 * k), 2.2 * (1.0 - k),
			Color(1.0, 1.0, 0.92, 0.75 * (1.0 - k)))


## 乌龟吃到饭团：一圈青色水纹往下压 + 两道向后的速度线。
func _draw_rice_dive(t: float, c: Vector2) -> void:
	var fade := 1.0 - smoothstep(0.5, 1.0, t)
	var r := 16.0 + 46.0 * t
	draw_set_transform(c + Vector2(0.0, 18.0), 0.0, Vector2(1.0, 0.42))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(0.62, 0.95, 1.0, 0.75 * fade), 2.4)
	draw_arc(Vector2.ZERO, r * 0.66, 0.0, TAU, 20, Color(0.75, 0.98, 1.0, 0.5 * fade), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 2:
		var y := c.y - 6.0 + float(i) * 14.0
		var ln := 26.0 + 34.0 * t
		draw_line(Vector2(c.x - 30.0 - ln, y), Vector2(c.x - 26.0, y),
			Color(0.70, 0.96, 1.0, 0.55 * fade), 2.6)
