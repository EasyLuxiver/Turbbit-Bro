extends Node2D
## 兔子的整身状态贴图：下蹲 / 被撞。
## 下蹲和被撞不再是 rig 摆骨骼，而是画师画的整身图；切换时 0.12s 压扁。
## 画在所有角色之上；显示整身图时把 rig 的兔子拆件隐藏。

const S = 0.26 * 1.942 * 0.40  # 拆件刻度 × 放大到壳 × rig 全局缩放
const SHEET = "res://art_source/sheets/"

var race: Node
var _crouch: Texture2D
var _hit: Texture2D
var _breath: Texture2D
var _eye_l: Texture2D
var _eye_r: Texture2D
var _fx: Texture2D
var _eye_l_off := Vector2.ZERO
var _eye_r_off := Vector2.ZERO
var _fx_off := Vector2.ZERO
var _shown := ""
var _switch_t := 99.0
var _rig_hidden := false
var _last_want := ""


func _ready() -> void:
	# 压在正片叠底（z=39）下面：憋气整身图也要吃到水下压暗。
	z_index = 35
	z_as_relative = false
	var hit_full := _load_full("兔子撞晕-身体2.0.png")
	var hit_rect: Rect2 = hit_full.get_used_rect() if hit_full != null else Rect2()
	_hit = _make(hit_full)
	_crouch = _make(_load_full("兔子下蹲.png"))
	_breath = _make(_load_full("兔子憋气.png"))
	var el := _load_full("兔子撞晕-放在左边的眼镜2.0.png")
	var er := _load_full("兔子撞晕-放在右边的眼睛.png")
	var fx := _load_full("兔子撞晕-特效.png")
	if el != null:
		_eye_l_off = Vector2(el.get_used_rect().position) - Vector2(hit_rect.position)
	if er != null:
		_eye_r_off = Vector2(er.get_used_rect().position) - Vector2(hit_rect.position)
	if fx != null:
		_fx_off = Vector2(fx.get_used_rect().position) - Vector2(hit_rect.position)
	_eye_l = _make(el)
	_eye_r = _make(er)
	_fx = _make(fx)


func _load_full(fn: String) -> Image:
	var path := SHEET + fn
	# Web 构建里 res:// 在 PCK 内，Image.load_from_file 读不到；
	# 必须用 load() 拿导入后的纹理，再取图像。
	var tex := load(path) as Texture2D
	if tex != null:
		var img := tex.get_image()
		if img != null:
			img.decompress()
			return img
	if not FileAccess.file_exists(path):
		return null
	var img2 := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img2 == null:
		return null
	img2.decompress()
	return img2


func _make(img: Image) -> Texture2D:
	if img == null:
		return null
	var r := img.get_used_rect()
	if r.size.x < 1 or r.size.y < 1:
		return null
	return ImageTexture.create_from_image(img.get_region(r))


func _process(delta: float) -> void:
	if race == null or race.rabbit == null or race.cutout_rig == null:
		return
	var st := String(race.rabbit.state)
	var want := ""
	if st == "STUNNED" or st == "PASSED_OUT":
		want = "hit"
	elif st == "CROUCHING":
		want = "crouch"
	elif race.rabbit.position.y > race.WATER_DRAW_Y + 12.0:
		# 只看兔子自己：身体/头到了水线以下才憋气；
		# 乌龟下潜但兔子跳在空中时不再误触发。
		want = "breath"
	if want != _shown:
		_shown = want
		_switch_t = 0.0
	_switch_t += delta
	var hide_rig := want != "" and not bool(race.get_meta("intro_dock", false))
	if hide_rig != _rig_hidden:
		_rig_hidden = hide_rig
		if race.cutout_rig.has_method("set_rabbit_parts_visible"):
			race.cutout_rig.set_rabbit_parts_visible(not hide_rig)
	# 2026-12-01：只在有整身图或刚切到空的这一帧重画，空闲时不再每帧重画。
	if want != "" or _last_want != "":
		queue_redraw()
	_last_want = want


func _draw() -> void:
	if race == null or race.cutout_rig == null or _shown == "":
		return
	if bool(race.get_meta("intro_dock", false)):
		return
	var rig = race.cutout_rig
	# 用兔子控制器自己的位置当脚底（它的 position 就是壳上的落点），
	# 不要去取 sprite 的 AABB——那是整张 396x378 画布，含大量透明边。
	var dy := 62.0 if (race.turtle != null and race.turtle.diving) else 52.0
	var foot := Vector2(race.rabbit.position.x, race.rabbit.position.y + dy)
	var t := Time.get_ticks_msec() * 0.001
	var jitter := 0.0
	if _shown == "hit":
		jitter = sin(t * 55.0) * maxf(0.0, 2.0 - _switch_t * 8.0)
	# 切换压扁：0.12s 内 1.1 × 0.88，绕脚底
	var sq := exp(-_switch_t * 22.0)
	var sx := 1.0 + 0.10 * sq
	var sy := 1.0 - 0.12 * sq
	draw_set_transform(foot + Vector2(jitter, 0.0), 0.0, Vector2(sx, sy))
	if _shown == "crouch" and _crouch != null:
		var w := _crouch.get_width() * S
		var h := _crouch.get_height() * S
		draw_texture_rect(_crouch, Rect2(-w * 0.5, -h, w, h), false)
	elif _shown == "breath" and _breath != null:
		var bw2 := _breath.get_width() * S
		var bh2 := _breath.get_height() * S
		draw_texture_rect(_breath, Rect2(-bw2 * 0.5, -bh2, bw2, bh2), false)
	elif _shown == "hit" and _hit != null:
		var bw := _hit.get_width() * S
		var bh := _hit.get_height() * S
		if _fx != null:
			# 2026-11-26（制作人）：撞击火星要淡出，不是一直挂着。
			var fw := _fx.get_width() * S
			var fh := _fx.get_height() * S
			var fade := clampf(1.0 - maxf(0.0, _switch_t - 0.55) / 0.30, 0.0, 1.0)
			draw_texture_rect(_fx, Rect2(
				-bw * 0.5 + _fx_off.x * S, -bh + _fx_off.y * S, fw, fh),
				false, Color(1, 1, 1, 0.92 * fade))
		draw_texture_rect(_hit, Rect2(-bw * 0.5, -bh, bw, bh), false)
		for e in [[_eye_r, _eye_r_off, 1.0], [_eye_l, _eye_l_off, -1.0]]:
			var tex: Texture2D = e[0]
			if tex == null:
				continue
			var off: Vector2 = e[1]
			var spin: float = e[2]
			var ew := tex.get_width() * S
			var eh := tex.get_height() * S
			var ex := -bw * 0.5 + off.x * S + ew * 0.5
			var ey := -bh + off.y * S + eh * 0.5
			ex += cos(spin * t * 6.0) * 2.0
			ey += sin(spin * t * 6.0) * 2.0
			draw_set_transform(foot + Vector2(jitter + ex, ey),
				deg_to_rad(spin * t * 540.0), Vector2.ONE)
			draw_texture_rect(tex, Rect2(-ew * 0.5, -eh * 0.5, ew, eh), false)
			draw_set_transform(foot + Vector2(jitter, 0.0), 0.0,
				Vector2(sx, sy))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
