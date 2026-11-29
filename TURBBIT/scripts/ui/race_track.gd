extends Control
## 顶部赛程：用设置包的“音量条”当轨道；左端是兔子和乌龟叠着的头像（微微上下），
## 右端是魔法师。每通过一个障碍，进度平滑前移一点。

const BAR := preload("res://assets/menu/settings/bar.png")
const P_RABBIT := preload("res://art_source/ui/avatars_1124/avatar_rabbit.png")
## 2026-11-26（制作人）：赛程右端换成她给的魔法师头像（头像2）。
## 新图还没进导入缓存，preload 会解析失败，所以运行时加载。
const WIZARD_PATH := "res://assets/art/wizard_avatar.png"
var _wizard_tex: Texture2D
const P_TURTLE := preload("res://art_source/ui/avatars_1124/avatar_turtle.png")

var progress := 0.0
var wizard := 0.0
var caught := false

var _shown := 0.0
var _nudge := 0.0
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wizard_tex = load(WIZARD_PATH) as Texture2D
	if _wizard_tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(WIZARD_PATH))
		if img != null:
			_wizard_tex = ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	_t += delta
	if progress > _shown + 0.0005:
		_nudge = 7.0
	_shown = lerpf(_shown, clampf(progress, 0.0, 1.0),
		clampf(12.0 * delta, 0.0, 1.0))
	_nudge = maxf(_nudge - 26.0 * delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	# 2026-11-28（制作人）：不要在整条后面垫奶油底——bar.png 本身就是白笔触。
	# 奶油色用来做「已经跑过的部分」，替掉原来的黄棕色进度条。
	draw_texture_rect(BAR, Rect2(0.0, 0.0, w, h), false)
	var pad := 10.0
	var fill_w := maxf(0.0, (w - pad - 26.0) * _shown)
	var paper := Color(0.985, 0.955, 0.88, 1.0)
	# 圆头胶囊，高度贴着笔触内缘，读作“纸面往前铺”。
	var fy := h * 0.5
	# 2026-11-28（制作人）：进度条太粗——收到笔触内缘一带（0.30h → 0.16h）。
	var r := h * 0.16
	if fill_w > r * 2.0:
		draw_circle(Vector2(pad + r, fy), r, paper)
		draw_circle(Vector2(pad + fill_w - r, fy), r, paper)
		draw_rect(Rect2(pad + r, fy - r, maxf(fill_w - r * 2.0, 0.0), r * 2.0), paper)
	# 玩家标记：兔子 + 乌龟头像叠着，微微上下。
	# 制作人 2026-11-24：两张脸都要看得见——左上兔子、右下乌龟，只叠一角。
	var x := pad + fill_w + _nudge
	var cy := h * 0.5
	var bob := sin(_t * 4.2) * 1.6
	# 2026-11-28（制作人）：头像再放大一档。
	_draw_avatar(P_TURTLE, Vector2(x + 13.0, cy + 8.0 + bob * 0.6), 34.0)
	_draw_avatar(P_RABBIT, Vector2(x - 13.0, cy - 12.0 + bob), 38.0)
	# 2026-11-28（制作人）：魔法师不钉在右端，按自己的进度走在龟兔前面，
	# 玩家才能感觉到“在追他”。位置由 race.wizard_progress() 给。
	var wx := pad + (w - pad - 26.0) * clampf(wizard, 0.0, 1.0)
	if caught:
		draw_circle(Vector2(wx, cy), 20.0, Color(1.0, 0.86, 0.35, 0.22))
	_draw_avatar(_wizard_tex, Vector2(wx, cy), 52.0)


## 头像按原始比例塞进方框，不拉扁；两张脸叠着时各自露出五官。
func _draw_avatar(tex: Texture2D, center: Vector2, box: float) -> void:
	if tex == null:
		return
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	var fit := minf(box / tw, box / th)
	var rw := tw * fit
	var rh := th * fit
	draw_texture_rect(tex,
		Rect2(center - Vector2(rw, rh) * 0.5, Vector2(rw, rh)), false)
