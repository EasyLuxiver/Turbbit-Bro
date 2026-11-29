extends Node2D
## 乌龟撞击火星（2026-11-26 制作人定稿：只做特效，不换整身）。
## 头部的“撞晕头 + 两只眼”由 cutout_rig 在 t_head 上换贴图完成，
## 身体（腿脚/前鳍/后鳍/尾巴）保持拆件原样。
## 这里只负责：头前的一簇火星，不旋转、最后 0.35 s 淡出。

const FX := "res://assets/art/turtle_hit/hit_fx.png"
## 火星烘焙高度（画布像素），绘制时按 FX_SCALE 缩到游戏尺寸。
const FX_BAKE_H := 380.0
## 撞晕转圈眼：屏幕上眼睛的宽度（世界像素）。头宽约 45 px，12 刚好不压描边。
const EYE_W := 12.0
const FX_SCALE := 0.26
const DURATION := 0.9

var race: Node

var _fx: Texture2D
var _eye_l: Texture2D
var _eye_r: Texture2D


func _ready() -> void:
	z_index = 36
	z_as_relative = false
	var img := _load(FX)
	if img == null:
		return
	var r := img.get_used_rect()
	if r.size.x < 1:
		return
	var reg := img.get_region(r)
	var k := FX_BAKE_H / float(reg.get_height())
	reg.resize(maxi(1, int(reg.get_width() * k)), int(FX_BAKE_H),
		Image.INTERPOLATE_LANCZOS)
	_fx = ImageTexture.create_from_image(reg)
	# 2026-11-28（制作人）：撞晕的转圈眼用美术 sheet 里的那两张
	# （乌龟撞击-左眼 / 右眼），已经从 sheet 裁好放进 assets/art/turtle_hit/。
	_eye_l = load("res://assets/art/turtle_hit/hit_eye_l.png") as Texture2D
	_eye_r = load("res://assets/art/turtle_hit/hit_eye_r.png") as Texture2D


func _process(delta: float) -> void:
	if race == null:
		return
	# 2026-11-26：计时器在这里递减——之前重写后忘了递减，撞晕脸会一直挂着。
	var t := float(race.turtle_hit_fx_t)
	if t <= 0.0:
		return
	race.turtle_hit_fx_t = maxf(t - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if _fx == null or race == null or race.turtle == null:
		return
	var left := float(race.turtle_hit_fx_t)
	if left <= 0.0:
		return
	if bool(race.get_meta("intro_dock", false)):
		return
	var rig = race.cutout_rig
	if rig == null or not rig.bones.has("t_head"):
		return
	# 用头骨的全局位置（头骨原点就是头的支点，≈头中心）。
	var bone: Vector2 = rig.bones["t_head"].global_position
	# 火星放在头右侧旁边，不叠在头上。
	var c: Vector2 = bone + Vector2(56.0, -22.0)
	var t := 1.0 - clampf(left / DURATION, 0.0, 1.0)
	var pulse := 1.0 + 0.10 * sin(t * TAU * 2.0)
	var alpha := clampf(left / 0.35, 0.0, 1.0)
	# 两只转圈的眼睛：美术给的两张，各自反方向转（尺寸按头宽归一，不跟原画大小走）。
	var spin := t * 540.0
	for spec in [[_eye_l, Vector2(8.0, -20.0), 1.0],
			[_eye_r, Vector2(27.0, -22.0), -1.0]]:
		var tex: Texture2D = spec[0]
		if tex == null:
			continue
		var pos: Vector2 = bone + (spec[1] as Vector2)
		var k2: float = EYE_W / maxf(float(tex.get_width()), 1.0)
		draw_set_transform(pos, deg_to_rad(spin * float(spec[2])), Vector2(k2, k2))
		draw_texture(tex, -Vector2(tex.get_width(), tex.get_height()) * 0.5,
			Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_set_transform(c, 0.0, Vector2(FX_SCALE * pulse, FX_SCALE * pulse))
	draw_texture(_fx, -Vector2(_fx.get_width(), _fx.get_height()) * 0.5,
		Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _load(fn: String) -> Image:
	var path := fn
	var tex := load(path) as Texture2D
	var img: Image = tex.get_image() if tex != null else null
	if img == null and FileAccess.file_exists(path):
		img = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null:
		return null
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img
