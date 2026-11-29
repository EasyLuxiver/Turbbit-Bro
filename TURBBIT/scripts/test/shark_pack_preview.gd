extends Node2D
## 鲨群老大 / 胖鲨 的待机+上冲预览（2026-11-27）。
## 只做预览，不进游戏；数值照抄 race.gd 里的画法：
##   待机 = _draw_pack_shark（232*s 宽，按帧循环，110 ms 一帧）
##   上冲 = _draw_pack_shark_rising（竖版帧 0.16 s 交叉淡入 + 轻微旋转/放大）
## 每帧存 PNG，外面用 PIL 拼 GIF。
## 运行：Godot --path TURBBIT res://scenes/shark_pack_preview.tscn

const FPS := 30
const W := 640
const H := 360
const OUT := "res://screenshots/shark_pack_preview"

const IDLE_STEP := 110.0 / 1000.0   # 和游戏里一样 110 ms 一帧
const RISE_TIME := 0.16

var _frame := 0
var _total := 0
var _boss: Array[Texture2D] = []
var _boss_up: Texture2D
var _fat: Array[Texture2D] = []
var _fat_up: Texture2D
var _thin: Array[Texture2D] = []
var _thin_up: Texture2D


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for i in range(0, 4):
		var tex := load("res://assets/art/sharks_1127/boss_%02d.png" % i) as Texture2D
		if tex != null:
			_boss.append(tex)
	for i in range(1, 4):
		var tex := load("res://assets/art/sharks_1127/fat_%02d.png" % i) as Texture2D
		if tex != null:
			_fat.append(tex)
	_boss_up = load("res://assets/art/sharks_1127/boss_up.png") as Texture2D
	_fat_up = load("res://assets/art/sharks_1127/fat_up.png") as Texture2D
	for i in range(1, 4):
		var t3 := load("res://assets/art/sharks_1127/thin_%02d.png" % i) as Texture2D
		if t3 != null:
			_thin.append(t3)
	_thin_up = load("res://assets/art/sharks_1127/thin_up.png") as Texture2D
	# 老大 1.1 s 待机 + 0.16 s 上冲 + 0.6 s 停 + 0.35 s 回落 = 2.21 s
	# 胖鲨同样，再留 0.2 s 间隔。
	_total = int(ceil(2.21 * FPS)) * 3 + 16
	print("PREVIEW frames boss=%d fat=%d up=%s/%s" % [_boss.size(), _fat.size(),
		str(_boss_up != null), str(_fat_up != null)])
	set_process(true)


func _process(_delta: float) -> void:
	if _frame >= _total:
		get_tree().quit()
		return
	queue_redraw()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/f_%03d.png" % [ProjectSettings.globalize_path(OUT), _frame])
	_frame += 1


func _draw() -> void:
	# 视口是项目逻辑分辨率（1920x1080），设计稿按 640x360 排，因此整体放大 S 倍。
	var vp := get_viewport_rect().size
	var S := vp.x / float(W)
	# 背景：上方天空、下方水，方便判断剪影和对比。
	draw_rect(Rect2(0, 0, W * S, 150 * S), Color(0.62, 0.82, 0.92))
	draw_rect(Rect2(0, 150 * S, W * S, (H - 150) * S), Color(0.10, 0.26, 0.38))
	draw_rect(Rect2(0, 150 * S, W * S, 4 * S), Color(0.85, 0.95, 1.0, 0.7))
	var t := float(_frame) / FPS
	var half := 2.21
	var who := "boss"
	var local := t
	if t >= half * 2.0 + 0.2:
		who = "thin"
		local = t - half * 2.0 - 0.2
	elif t >= half + 0.1:
		who = "fat"
		local = t - half - 0.1
	var frames: Array[Texture2D] = _boss
	var up_tex: Texture2D = _boss_up
	var scl := 1.28
	if who == "fat":
		frames = _fat
		up_tex = _fat_up
		scl = 0.95
	elif who == "thin":
		frames = _thin
		up_tex = _thin_up
		scl = 0.72
	var origin := Vector2(W * 0.5, 250.0) * S
	var rect := Rect2(Vector2(W * 0.5 - 35.0, 96.0) * S, Vector2(70, 192) * S)
	# 时间线：0–1.1 待机循环；1.1–1.26 上冲过渡；1.26–1.86 停在上冲；之后回落。
	if local < 1.1:
		_draw_idle(frames, origin, scl * S, local)
	elif local < 1.1 + RISE_TIME:
		var k := (local - 1.1) / RISE_TIME
		_draw_idle(frames, origin, scl * S, local, 1.0 - k)
		_draw_rise(up_tex, rect, k)
	elif local < 1.86:
		_draw_rise(up_tex, rect, 1.0)
	else:
		var k2 := clampf((local - 1.86) / 0.35, 0.0, 1.0)
		_draw_rise(up_tex, rect, 1.0 - k2)
		_draw_idle(frames, origin, scl * S, local, k2)
	# 标题
	var font := Locale.heading_font if Locale.heading_font != null 		else ThemeDB.fallback_font
	var label := "BOSS 老大" if who == "boss" else ("FAT 胖鲨" if who == "fat" else "THIN 瘦鲨")
	draw_string(font, Vector2(20, 32) * S, label, HORIZONTAL_ALIGNMENT_LEFT, -1,
		int(22 * S), Color(1, 1, 1, 0.92))
	var phase_txt := "待机" if local < 1.1 else "上冲"
	draw_string(font, Vector2(20, 60) * S, phase_txt, HORIZONTAL_ALIGNMENT_LEFT, -1,
		int(18 * S), Color(1, 0.92, 0.6, 0.9))
	# 参考线：水面
	draw_line(Vector2(0, 150) * S, Vector2(W, 150) * S, Color(1, 1, 1, 0.25), 1.0 * S)


func _draw_idle(frames: Array[Texture2D], p: Vector2, s: float, local: float,
		alpha: float = 1.0) -> void:
	if frames.is_empty():
		return
	var idx := int(local / IDLE_STEP) % frames.size()
	var tex: Texture2D = frames[idx]
	var w := 232.0 * s
	var h := w * float(tex.get_height()) / float(tex.get_width())
	draw_texture_rect(tex, Rect2(p - Vector2(w, h) * 0.5, Vector2(w, h)), false,
		Color(1, 1, 1, alpha))


func _draw_rise(up_tex: Texture2D, rect: Rect2, k: float) -> void:
	if up_tex == null:
		return
	var ease := k * k * (3.0 - 2.0 * k)
	var w := rect.size.x * 2.35
	var h := w * float(up_tex.get_height()) / float(up_tex.get_width())
	var scale_k := 0.92 + 0.08 * ease
	var c := Vector2(rect.get_center().x, rect.end.y - h * 0.5 * scale_k)
	draw_set_transform(c, deg_to_rad(-10.0) * (1.0 - ease),
		Vector2(scale_k, scale_k))
	draw_texture_rect(up_tex, Rect2(-w * 0.5, -h * 0.5, w, h), false,
		Color(1, 1, 1, ease))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
