extends Node2D
## 动作特效试片（2026-11-26）。只做预览，不进游戏。
## 六种效果按顺序播一遍，每一帧存成 PNG，外面用 PIL 拼 GIF。
## 运行：godot --path . scenes/fx_preview.tscn（带窗口，headless 不能渲染）

const FPS := 30
const W := 480
const H := 300
const OUT_DIR := "res://screenshots/fx_preview"

const FXS := ["rice_eat", "jump_dust", "land_dust", "swap_poof", "dash_lines", "bubbles"]
const FX_CN := {
	"rice_eat": "吃下饭团", "jump_dust": "兔子起跳", "land_dust": "兔子落地",
	"swap_poof": "SHIFT 换人", "dash_lines": "冲刺", "bubbles": "气泡上浮",
}
const DUR := {  # 每个效果播多久（秒）
	"rice_eat": 0.45, "jump_dust": 0.35, "land_dust": 0.40,
	"swap_poof": 0.30, "dash_lines": 0.55, "bubbles": 1.0,
}

var _frame := 0
var FXS_RUN: Array = FXS
var _parts: Array[Texture2D] = []
var _total := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	# 用兔子的真实拆件贴一张静态角色，特效才看得出在角色身上是什么样
	for n in ["nr_foot_l", "nr_foot_r", "nr_short", "nr_torso", "nr_arm_l",
			"nr_arm_r", "nr_head", "nr_ear_l", "nr_ear_r"]:
		var path := "res://assets/art/rabbit_parts/%s.png" % n
		if ResourceLoader.exists(path):
			_parts.append(load(path))
	var only := OS.get_environment("FX_ONLY")
	if only != "":
		FXS_RUN = [only]
	for k in FXS_RUN:
		_total += int(ceil(float(DUR[k]) * FPS))
	set_process(true)


func _process(_delta: float) -> void:
	if _frame >= _total:
		get_tree().quit()
		return
	queue_redraw()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/f_%03d.png" % [ProjectSettings.globalize_path(OUT_DIR), _frame])
	_frame += 1


func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.776, 0.894, 0.965))
	# 找当前播到哪个效果
	var acc := 0.0
	var kind: String = FXS_RUN[0]
	var t := 0.0
	var elapsed := float(_frame) / FPS
	for k in FXS_RUN:
		var d := float(DUR[k])
		if elapsed < acc + d:
			kind = k
			t = (elapsed - acc) / d
			break
		acc += d
	draw_fx(kind, clampf(t, 0.0, 1.0))
	# 标题
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(24, 40), FX_CN[kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 24,
		Color(0.14, 0.12, 0.10))
	draw_string(font, Vector2(24, H - 20), "BRO FX preview", HORIZONTAL_ALIGNMENT_LEFT,
		-1, 14, Color(0.14, 0.12, 0.10, 0.5))


## 角色占位：只为了看特效贴在身上的样子，不是最终画法。
func _draw_standin() -> void:
	var c := Vector2(W * 0.5, H * 0.58)
	if _parts.size() >= 5:
		var torso: Texture2D = _parts[3]
		var head: Texture2D = _parts[6]
		var k := 0.62
		draw_texture_rect(torso, Rect2(c + Vector2(-torso.get_width() * k * 0.5,
			-torso.get_height() * k * 0.42), torso.get_size() * k), false)
		draw_texture_rect(head, Rect2(c + Vector2(-head.get_width() * k * 0.5,
			-head.get_height() * k * 1.05), head.get_size() * k), false)
	else:
		draw_circle(c, 26.0, Color(0.95, 0.75, 0.62))


func draw_fx(kind: String, t: float) -> void:
	var c := Vector2(W * 0.5, H * 0.58)
	match kind:
		"rice_eat":
			# 白闪 + 四颗星往外炸（参考 collect-burst）
			if t < 0.18:
				draw_circle(c, 26.0 * (1.0 - t / 0.18) + 6.0,
					Color(1, 1, 1, 0.85 * (1.0 - t / 0.18)))
			var k := clampf((t - 0.10) / 0.65, 0.0, 1.0)
			if t > 0.10:
				for i in 4:
					var a := TAU * float(i) / 4.0 + 0.6
					var p := c + Vector2(cos(a), sin(a)) * (10.0 + 46.0 * k)
					_star(p, 9.0 * (1.0 - k), Color(1, 0.95, 0.55, 1.0 - k))
		"jump_dust":
			# 起跳：脚下一小团烟，3 帧散开
			for i in 3:
				var k := clampf(t * 1.6 - float(i) * 0.18, 0.0, 1.0)
				if k <= 0.0 or k >= 1.0:
					continue
				var p := c + Vector2(-18.0 + float(i) * 18.0, 16.0 + 10.0 * k)
				draw_circle(p, 5.0 + 9.0 * k, Color(0.86, 0.89, 0.92, 0.55 * (1.0 - k)))
		"land_dust":
			# 落地：压扁 + 一圈尘土
			var k := clampf(t / 0.8, 0.0, 1.0)
			var rx := 14.0 + 44.0 * k
			draw_set_transform(c + Vector2(0, 18), 0.0, Vector2(1.0, 0.34))
			draw_arc(Vector2.ZERO, rx, 0.0, TAU, 28,
				Color(0.82, 0.86, 0.9, 0.6 * (1.0 - k)), 4.0 * (1.0 - k) + 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in 5:
				var a := PI + PI * float(i) / 4.0
				var p := c + Vector2(0, 18) + Vector2(cos(a), sin(a)) * (14.0 + 40.0 * k)
				draw_circle(p, 4.0 * (1.0 - k), Color(0.86, 0.89, 0.92, 0.5 * (1.0 - k)))
		"swap_poof":
			# 换人：一圈白 + 两侧小烟
			var k := clampf(t, 0.0, 1.0)
			draw_arc(c, 12.0 + 26.0 * k, 0.0, TAU, 24,
				Color(1, 1, 1, 0.8 * (1.0 - k)), 3.0)
			for i in 4:
				var a := TAU * float(i) / 4.0 + 0.78
				var p := c + Vector2(cos(a), sin(a)) * (10.0 + 24.0 * k)
				draw_circle(p, 6.0 * (1.0 - k), Color(1, 1, 1, 0.7 * (1.0 - k)))
		"dash_lines":
			# 2026-11-26 制作人定案：冲刺 = 水花尾浪（不做长条、不做拖尾）。
			# 壳后喷起一片白色水花 + 泡沫点，0.45 s 内散开淡出；
			# 起步 0–15% 在脚下给一记白闪，让“我按了”有即时反馈。
			var k := clampf(t, 0.0, 1.0)
			var origin := c + Vector2(-16.0, 16.0)
			if k < 0.16:
				var q := k / 0.16
				draw_circle(origin, 26.0 * (1.0 - q) + 6.0,
					Color(1, 1, 1, 0.75 * (1.0 - q)))
			var grow := minf(k * 2.6, 1.0)
			var fade := 1.0 - smoothstep(0.55, 1.0, k)
			# 主水花：7 条从壳后向后扇形喷出的水舌，每条一个锥形
			for i in 7:
				var f := float(i) / 6.0
				var ang := lerpf(-0.95, 0.45, f)   # 向上居多，末端往水面压
				var dir := Vector2(-cos(ang), -sin(ang))
				var ln := (46.0 + 34.0 * sin(f * PI)) * grow
				var w := 7.5 * (0.45 + 0.55 * sin(f * PI)) * (1.0 - 0.35 * k)
				var tip := origin + dir * ln
				var side := Vector2(-dir.y, dir.x) * w
				if ln < 3.0 or w < 0.6:
					continue
				draw_colored_polygon(PackedVector2Array([
					origin + side * 0.4, tip + side * 0.15, tip - side * 0.15,
					origin - side * 0.4]),
					Color(1, 1, 1, 0.80 * fade))
				draw_circle(tip, w * 0.62, Color(1, 1, 1, 0.80 * fade))
			# 泡沫点：向外散开的小圆，越远越淡
			for i in 9:
				var f := float(i) / 8.0
				var ang := lerpf(-1.15, 0.55, f)
				var dir := Vector2(-cos(ang), -sin(ang))
				var d := (24.0 + 52.0 * fmod(float(i) * 0.37, 1.0)) * grow
				var p := origin + dir * d + Vector2(0.0, 10.0 * k * k)
				draw_circle(p, 3.4 * (1.0 - 0.4 * k), Color(1, 1, 1, 0.62 * fade))
			# 水面白沫：贴着水面横着铺开，压住“这是在水里”的读法
			var foam_w := 30.0 + 90.0 * grow
			draw_set_transform(origin + Vector2(-foam_w * 0.35, 12.0), 0.0,
				Vector2(1.0, 0.28))
			draw_arc(Vector2.ZERO, foam_w * 0.55, 0.0, TAU, 26,
				Color(1, 1, 1, 0.45 * fade), 5.0 * fade + 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"bubbles":
			# 复用游戏里氧气泡的画法：淡色圆 + 左上高光 + 轻微脉冲，只调大小。
			for i in 5:
				var k := fmod(t + float(i) * 0.18, 1.0)
				var p := c + Vector2(-26.0 + float(i) * 13.0 + sin(k * TAU + float(i)) * 4.0,
					40.0 - 90.0 * k)
				var r := 6.0 + float(i % 3) * 3.0
				_bubble(p, r, 1.0 - k * 0.55)


func _bubble(p: Vector2, r: float, a: float) -> void:
	# 和 oxygen_overlay 一致的泡泡：填充 + 描边 + 左上高光。
	var t := Time.get_ticks_msec() * 0.006
	var pulse := 0.9 + 0.1 * absf(sin(t * 2.2 + p.x * 0.05))
	draw_circle(p, r, Color(0.86, 0.97, 1.0, 0.30 * a * pulse))
	draw_arc(p, r, 0.0, TAU, 20, Color(0.92, 0.99, 1.0, 0.75 * a * pulse), 1.8)
	draw_circle(p + Vector2(-r * 0.34, -r * 0.34), r * 0.30,
		Color(1, 1, 1, 0.65 * a * pulse))


func _star(p: Vector2, r: float, col: Color) -> void:
	if r <= 0.5:
		return
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * float(i) / 8.0
		var rr := r if i % 2 == 0 else r * 0.42
		pts.append(p + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)
