extends Control
## 主菜单专项（2026-11-21）：
## 中央是“兔子举着乌龟、身上沾着史莱姆药水”的场景，中央偏下是纯文字菜单。
## 不使用矩形按钮/面板作为主菜单；设置/退出确认沿用已有纸面子页。

const LevelDataScript = preload("res://scripts/systems/level_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const BrushOption = preload("res://scripts/ui/brush_option_button.gd")
const SettingsPanelScript = preload("res://scripts/ui/settings_panel.gd")
const RaceScript = preload("res://scripts/race.gd")

const OPT_UNSEL := Color(1.0, 0.96, 0.88)
const OPT_SEL := Color(1.0, 0.82, 0.42)
const OPT_DARK := Color(0.16, 0.09, 0.05)
## 2026-11-28（制作人）：电影式谢幕。纯文字、中英双行，从屏幕下方向上滚。
const CREDIT_ROLL_TIME := 34.0
## 2026-11-28（制作人）：语言是中文就显示中文、是英文就显示英文——
## 不是中英同时出现。职位名走 Locale，名字本身不翻译。
const CREDITS := [
	{"key": "credits.role.music", "name": "sally11xx"},
	{"key": "credits.role.obstacle", "name": "soap-box123"},
	{"key": "credits.role.visual", "name": "ayin-y16"},
	{"key": "credits.role.character", "name": "Trurwy_765"},
	{"key": "credits.role.lead", "name": "EasyLuxiver"},
]

var _settings_open := false
var _credits_open := false
var _quit_confirm_open := false
var _root: Control
var _focusables: Array[Button] = []
var _focus_index := 0
var _starting := false
var _race_warm_done := false

var _t := 0.0
var _credits_view: Control
var _credits_col: VBoxContainer
var _credits_t := 0.0
## 玩家用滚轮翻过之后，自动滚动停住（可以慢慢看）。
var _credits_manual := false
var _bg_tex: Texture2D
## 制作人 2026-11-23：主菜单换成 home.zip 的分层整图。
var _home_sky: Texture2D
var _home_mid: Texture2D
var _home_ground: Texture2D
var _home_vignette: Texture2D
var _home_bottle: Texture2D
var _home_blob: Texture2D
var _start_btn: Button
var _option_buttons: Array[Button] = []
var _layers_ready := false
var _rig: Node2D
var _badge: TextureRect
var _selected: Button


func _ready() -> void:
	MusicManager.play("menu")
	queue_redraw()
	Locale.language_changed.connect(_on_language_changed)
	# 主菜单分层整图（home.zip）。旧的海岛背景/拆件 rig/史莱姆不再用于主菜单。
	_home_sky = _tex("res://assets/menu/home/6.png")
	_home_mid = _tex("res://assets/menu/home/5.png")
	_home_ground = _tex("res://assets/menu/home/2.png")
	_home_vignette = _tex("res://assets/menu/home/1.png")
	_home_bottle = _tex("res://assets/menu/home/4.png")
	_home_blob = _tex("res://assets/menu/home/3.png")
	_layers_ready = _home_sky != null and _home_blob != null
	var args := OS.get_cmdline_user_args()
	for a in args:
		if String(a).begins_with("--menu-focus="):
			_focus_index = clampi(int(String(a).substr(13)), 0, 3)
	if "--settings" in args or "--capture-settings" in args:
		_settings_open = true
	if "--capture-credits" in args:
		_credits_open = true
	_refresh()
	if not ("--capture-menu" in args or "--capture-settings" in args \
			or "--capture-menu-dynamics" in args or "--menu-soak" in args):
		_fade_in()
	if "--capture-menu-dynamics" in args:
		_capture_dynamics.call_deferred()
	elif "--menu-soak" in args:
		_menu_soak.call_deferred()
	elif "--capture-fade" in args:
		_capture_fade.call_deferred()
	elif "--capture-flow" in args:
		_capture_flow.call_deferred()
	elif "--capture-menu" in args:
		_capture_and_quit(_arg_after(args, "--capture-menu", "menu_v2.png"))
	elif "--capture-settings" in args:
		_capture_and_quit(_arg_after(args, "--capture-settings", "menu_v2_settings.png"))
	elif "--capture-credits" in args:
		_capture_and_quit(_arg_after(args, "--capture-credits", "menu_v2_credits.png"))
	elif "--autoplay" in args:
		GameManager.start_race.call_deferred()


func _tex(path: String) -> Texture2D:
	var tex := load(path) as Texture2D
	if tex != null:
		return tex
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return ImageTexture.create_from_image(img) if img != null else null


func _process(delta: float) -> void:
	_t += delta
	# 2026-12-01（制作人）：鼠标视差——整块画面跟着鼠标轻微移动，
	# 三层不同幅度，读作“镜头活着”，但没有任何物件错位。
	var vp_now := get_viewport_rect().size
	var mp := get_viewport().get_mouse_position()
	var target := Vector2((mp.x / maxf(vp_now.x, 1.0) - 0.5) * 2.0,
		(mp.y / maxf(vp_now.y, 1.0) - 0.5) * 2.0)
	_par = _par.lerp(Vector2(clampf(target.x, -1.0, 1.0),
		clampf(target.y, -1.0, 1.0)), clampf(3.0 * delta, 0.0, 1.0))
	if _credits_open:
		_tick_credits_roll(delta)
	if _menu_shown():
		_layout_main(get_viewport_rect().size)
	# 2026-12-01（制作人）：桌面端菜单卡顿来自“每帧同步加载一张大贴图”。
	# 只在 Web（没有线程加载）保留预热；桌面改用线程预加载场景，菜单不再顿。
	if not _race_warm_done:
		if OS.has_feature("web"):
			_race_warm_done = RaceScript.warm_textures_step(1)
		else:
			_race_warm_done = true
		if _race_warm_done:
			GameManager.prewarm_scene(GameManager.RACE_SCENE)
	queue_redraw()


func _menu_shown() -> bool:
	return not _settings_open and not _credits_open and not _quit_confirm_open


var _par := Vector2.ZERO


func _draw() -> void:
	var view := get_viewport_rect().size
	if not _layers_ready:
		draw_rect(Rect2(Vector2.ZERO, view), Color(0.58, 0.78, 0.97))
		return
	var sc := view.x / 1920.0
	var full := Vector2(1920, 1080)
	# 2026-11-29（制作人）：主菜单要更有“活着”的感觉。
	# 天空层做极慢的横向漂移（云在走），地面/暗角不动——不会有接缝。
	if _home_sky != null:
		var drift := sin(_t * 0.045) * 7.0 + fmod(_t * 1.3, 14.0) - 7.0
		draw_texture_rect(_home_sky,
			Rect2(Vector2(-10.0 + drift - _par.x * 3.0, -4.0 - _par.y * 2.0) * sc,
				full * sc + Vector2(22, 10) * sc), false)
	var par_depth := [_par.x * 5.0, _par.x * 8.0, _par.x * 11.0]
	var li := 0
	for tex in [_home_mid, _home_ground, _home_vignette]:
		if tex == null:
			li += 1
			continue
		var dx: float = par_depth[li]
		var dy: float = _par.y * (3.0 + float(li) * 2.0)
		li += 1
		draw_texture_rect(tex,
			Rect2(Vector2(-12.0 + dx, -12.0 + dy) * sc,
				full * sc + Vector2(24, 24) * sc), false)
	# 空气里的浮尘/花粉：向上飘 + 轻微左右摆，出画就从底部再来。
	for i in 34:
		var seed := fmod(float(i) * 0.6180339, 1.0)
		var sp := 8.0 + seed * 13.0
		var y := 1080.0 - fmod(_t * sp + seed * 1080.0, 1080.0)
		var x := fmod(seed * 1920.0 + sin(_t * 0.35 + seed * 6.283) * 30.0, 1920.0)
		var a := 0.20 + 0.12 * sin(_t * 0.8 + seed * 12.0)
		if a <= 0.02:
			continue
		var mr := (1.8 + seed * 2.4) * sc
		draw_circle(Vector2(x, y) * sc, mr * 2.1, Color(1.0, 0.98, 0.90, a * 0.22))
		draw_circle(Vector2(x, y) * sc, mr, Color(1.0, 0.99, 0.92, a))
	# 远处的大颗光斑（很慢、很淡）：给画面一点景深，不会读成“粒子特效”。
	for i in 8:
		var sd := fmod(float(i) * 0.381966 + 0.21, 1.0)
		var bx := fmod(sd * 2100.0 + _t * (4.0 + sd * 5.0), 2100.0) - 90.0
		var by := 120.0 + fmod(sd * 620.0 + _t * (2.0 + sd * 3.0), 620.0)
		var br := (7.0 + sd * 9.0) * sc
		draw_circle(Vector2(bx, by) * sc, br,
			Color(1.0, 0.98, 0.90, 0.055))
		draw_circle(Vector2(bx, by) * sc, br * 0.55,
			Color(1.0, 0.99, 0.94, 0.05))
	# 紫色魔法微粒：从下方缓缓升起，带一点辉光。和药水瓶同一套颜色，
	# 不会像“凭空加的粒子特效”。
	for i in 24:
		var sd := fmod(float(i) * 0.7548776 + 0.07, 1.0)
		var rise := 40.0 + sd * 26.0
		var y := 900.0 - fmod(_t * rise + sd * 820.0, 820.0)
		var x := 120.0 + fmod(sd * 1680.0 + sin(_t * 0.42 + sd * 6.283) * 34.0, 1680.0)
		var k := clampf((900.0 - y) / 820.0, 0.0, 1.0)
		var fade := sin(k * PI)
		var a := (0.30 + 0.20 * sin(_t * 1.3 + sd * 11.0)) * fade
		if a <= 0.02:
			continue
		var r := (2.2 + sd * 2.4) * sc
		draw_circle(Vector2(x, y) * sc, r * 2.4, Color(0.72, 0.52, 1.0, a * 0.30))
		draw_circle(Vector2(x, y) * sc, r, Color(0.92, 0.84, 1.0, a))
	# 天上几颗慢慢闪的星芒（魔法感，但很轻）。
	for i in 7:
		var sd := fmod(float(i) * 0.381966 + 0.13, 1.0)
		var tw := 0.5 + 0.5 * sin(_t * 1.1 + sd * 9.4)
		if tw < 0.55:
			continue
		var p := Vector2(240.0 + sd * 1450.0,
			90.0 + fmod(sd * 430.0, 300.0)) * sc
		var rad := (2.0 + tw * 3.0) * sc
		var col := Color(1.0, 0.96, 0.72, 0.35 * (tw - 0.55))
		draw_line(p - Vector2(rad, 0), p + Vector2(rad, 0), col, 1.4 * sc, true)
		draw_line(p - Vector2(0, rad), p + Vector2(0, rad), col, 1.4 * sc, true)
	# 每帧挑一张已解码的比赛贴图画一次（几乎透明），逼显卡提前上传；
	# 切场景时就不会因为一次上传几十张大图而卡住。
	if _race_warm_done:
		var wt: Texture2D = RaceScript.warm_draw_texture()
		if wt != null:
			draw_texture_rect(wt, Rect2(1.0, 1.0, 6.0, 6.0), false,
				Color(1, 1, 1, 0.01))
	# 药水瓶外的紫色光晕（画在瓶子后面，先画）。
	var bc := Vector2(812.0, 150.0) * sc
	for gi in 3:
		var gp := 0.5 + 0.5 * sin(_t * 1.6 + float(gi) * 0.7)
		draw_circle(bc, (24.0 + float(gi) * 9.0 + gp * 7.0) * sc,
			Color(0.62, 0.36, 0.95, 0.13 - float(gi) * 0.032))
	# 药水瓶：轻微浮动 + 呼吸，不抢 START。
	if _home_bottle != null:
		var c := Vector2(812.0, 138.5)
		# 制作人 2026-11-24：整瓶旋转/缩放像在“晃镜头”，改成自然的轻微浮动。
		# 药瓶是刚体：只上下漂 + 极小的左右摆，不做呼吸缩放。
		# 2026-11-26 制作人：药水瓶动得不明显，加大浮动幅度（约 2 倍）和一点点摆角。
		var off := Vector2.ZERO
		var rot := 0.0
		var sca := 1.0
		draw_set_transform(c * sc + off * sc, rot, Vector2(sca, sca) * sc)
		draw_texture_rect(_home_bottle, Rect2(-c, full), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# 瓶内紫色药液在流动：几颗小泡在瓶身里往上浮（跟着瓶子的浮动走）。
		bc += Vector2(0.0, sin(_t * 1.05) * 17.0)
		for bi in 4:
			var bk := fmod(_t * 0.32 + float(bi) * 0.25, 1.0)
			var bx := bc.x + sin(_t * 1.4 + float(bi) * 2.1) * 7.0 * sc
			var by := bc.y + (20.0 - 42.0 * bk) * sc
			draw_circle(Vector2(bx, by), maxf(1.0, 2.4 * (1.0 - bk)) * sc,
				Color(0.86, 0.70, 1.0, 0.55 * (1.0 - bk)))
		# 瓶外往上飘的紫色光点。
		for pi in 6:
			var pk := fmod(_t * 0.22 + float(pi) * 0.17, 1.0)
			var pp := bc + Vector2(sin(_t * 0.9 + float(pi) * 1.7) * 24.0,
				-(8.0 + 44.0 * pk)) * sc
			draw_circle(pp, maxf(0.8, 2.0 * (1.0 - pk)) * sc,
				Color(0.92, 0.82, 1.0, 0.50 * (1.0 - pk)))
	# 药水云（START）：比瓶子更慢、幅度更小；鼠标移上去只提亮一点。
	if _home_blob != null:
		var c2 := Vector2(978.5, 345.0)
		var hover := _start_btn != null and is_instance_valid(_start_btn) 			and _start_btn.has_focus()
		# 药水云是软的：轻微呼吸 + 慢漂，幅度不超过 2%，不要整块摇摆。
		var off2 := Vector2(sin(_t * 0.42 + 0.9) * 2.0, sin(_t * 0.78 + 0.6) * 4.0)
		var rot2 := sin(_t * 0.42) * 0.006
		var sca2 := (1.09 if hover else 1.06) + 0.030 * sin(_t * 1.1)
		var col := Color(1.06, 1.04, 1.04, 1.0) if hover else Color(1, 1, 1, 1)
		draw_set_transform(c2 * sc + off2 * sc, rot2, Vector2(sca2, sca2) * sc)
		draw_texture_rect(_home_blob, Rect2(-c2, full), false, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _build_ui() -> void:
	if not _focusables.is_empty():
		var owner := get_viewport().gui_get_focus_owner()
		var idx := _focusables.find(owner)
		if idx >= 0:
			_focus_index = idx
	if _root != null and is_instance_valid(_root):
		remove_child(_root)
		_root.queue_free()
	_root = null
	_focusables.clear()
	BrushOption.reset()
	var layer := Control.new()
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root = layer

	if _settings_open:
		# 制作人的设置包：底/云/四个标签/音量条/滑块/箭头/关闭。
		var panel := SettingsPanelScript.new()
		panel.closed.connect(_on_back)
		layer.add_child(panel)
		_focusables.clear()
		return

	if _credits_open:
		_build_credits_roll(layer)
		_focusables.clear()
		return

	_build_main(layer)
	if _quit_confirm_open:
		_build_quit_confirm(layer)
	_grab_focus.call_deferred()


func _build_main(layer: Control) -> void:
	# START = 画里的药水云本身：透明按钮盖在那块区域上。
	_start_btn = Button.new()
	_start_btn.flat = true
	_start_btn.focus_mode = Control.FOCUS_ALL
	_start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		_start_btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_start_btn.mouse_entered.connect(func() -> void: _start_btn.grab_focus())
	_start_btn.pressed.connect(_on_start)
	layer.add_child(_start_btn)
	# 下面三条：设置 / 制作人员名单 / 退出。默认奶油色条，悬停变紫色底。
	_option_buttons.clear()
	_option_buttons.append(_bar_option(layer, Locale.t("menu.settings"), _on_settings))
	_option_buttons.append(_bar_option(layer, Locale.t("menu.credits"), _on_credits))
	_option_buttons.append(_bar_option(layer, Locale.t("menu.quit"), _open_quit_confirm))
	_focusables.clear()
	_focusables.append(_start_btn)
	for b in _option_buttons:
		_focusables.append(b)
	for i in _focusables.size():
		var prev: Button = _focusables[(i - 1 + _focusables.size()) % _focusables.size()]
		var nxt: Button = _focusables[(i + 1) % _focusables.size()]
		_focusables[i].focus_neighbor_top = _focusables[i].get_path_to(prev)
		_focusables[i].focus_neighbor_bottom = _focusables[i].get_path_to(nxt)
	_layout_main(get_viewport_rect().size)


## 底部选项条：奶油底 + 墨线；hover/focus 时换成药水紫。
func _bar_option(layer: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	BrushOption.apply(b, 30)
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	b.button_down.connect(func() -> void: _press_scale(b, 0.96))
	b.button_up.connect(func() -> void: _press_scale(b, 1.0))
	b.pressed.connect(cb)
	layer.add_child(b)
	return b


## 按 1920x1080 的原图坐标摆按钮，窗口缩放时保持同一排版。
func _layout_main(view: Vector2) -> void:
	if _start_btn == null or not is_instance_valid(_start_btn):
		return
	var sx := view.x / 1920.0
	var sy := view.y / 1080.0
	_start_btn.position = Vector2(648.0 * sx, 142.0 * sy)
	_start_btn.size = Vector2(661.0 * sx, 406.0 * sy)
	var i := 0
	for b in _option_buttons:
		if not is_instance_valid(b):
			continue
		b.position = Vector2(742.0 * sx, (700.0 + float(i) * 72.0) * sy)
		b.size = Vector2(520.0 * sx, 58.0 * sy)
		b.add_theme_font_size_override("font_size", maxi(20, int(round(44.0 * sy))))
		i += 1


func _option(parent: VBoxContainer, key: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = Locale.t(key)
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(470, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 38)
	if Locale.heading_font != null:
		b.add_theme_font_override("font", Locale.heading_font)
	b.add_theme_color_override("font_color", OPT_UNSEL)
	b.add_theme_color_override("font_hover_color", OPT_SEL)
	b.add_theme_color_override("font_focus_color", OPT_SEL)
	b.add_theme_color_override("font_pressed_color", OPT_SEL)
	b.add_theme_color_override("font_outline_color", OPT_DARK)
	b.add_theme_constant_override("outline_size", 7)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.set_meta("base_text", Locale.t(key))
	b.focus_entered.connect(_on_option_focus.bind(b))
	b.focus_exited.connect(_on_option_blur.bind(b))
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	b.button_down.connect(func() -> void: _press_scale(b, 0.93))
	b.button_up.connect(func() -> void: _press_scale(b, 1.0))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _on_option_focus(b: Button) -> void:
	AudioManager.play_or("ui_move", "", -8.0)
	_selected = b
	for x in _focusables:
		if not is_instance_valid(x):
			continue
		var base := String(x.get_meta("base_text", x.text))
		x.text = ("▶  " + base) if x == b else base
		x.add_theme_color_override("font_color", OPT_SEL if x == b else OPT_UNSEL)
		_scale_to(x, 1.08 if x == b else 1.0, 0.15)


func _on_option_blur(b: Button) -> void:
	if _selected == b:
		return
	_scale_to(b, 1.0, 0.15)


func _scale_to(b: Button, s: float, dur: float) -> void:
	if not is_instance_valid(b):
		return
	b.pivot_offset = b.size * 0.5
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2(s, s), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _press_scale(b: Button, s: float) -> void:
	if not is_instance_valid(b):
		return
	b.pivot_offset = b.size * 0.5
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2(s, s), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## 2026-11-28（制作人）：电影式谢幕——纯文字、中英双行，整列从屏幕下方向上滚。
## 不引入任何素材：只画字，字体沿用游戏的荆南圆体。
## 数字加千分位，名单里读起来轻一点。
func _fmt_num(v: int) -> String:
	var t := str(v)
	var out := ""
	var c := 0
	for i in range(t.length() - 1, -1, -1):
		out = t[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "," + out
	return out


func _build_credits_roll(layer: Control) -> void:
	var vp := get_viewport_rect().size
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.045, 0.07, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(shade)
	_credits_view = Control.new()
	_credits_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_credits_view.clip_contents = true
	_credits_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_credits_view.gui_input.connect(func(e: InputEvent) -> void:
		if not (e is InputEventMouseButton) or not e.pressed:
			return
		var mb := e as InputEventMouseButton
		# 2026-12-01（制作人）：滚轮可回看名单；只有左键才返回主菜单。
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_on_back_credits()
		elif mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var dir := -1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
			_credits_t = clampf(_credits_t + dir * 1.2, 0.0, CREDIT_ROLL_TIME)
			_credits_manual = true)
	layer.add_child(_credits_view)
	_credits_col = VBoxContainer.new()
	var col_w: float = minf(vp.x * 0.72, 980.0)
	_credits_col.custom_minimum_size = Vector2(col_w, 0)
	_credits_col.size = Vector2(col_w, 0)
	_credits_col.position = Vector2((vp.x - col_w) * 0.5, vp.y)
	# 2026-11-29（制作人）：整体收紧一点。
	_credits_col.add_theme_constant_override("separation", 8)
	_credits_view.add_child(_credits_col)
	_credits_t = 0.0

	_roll_line("TURBBIT BRO!", 62, Color(1.0, 0.85, 0.35), 10)
	_roll_line(Locale.t("credits.title"), 30, Color(0.94, 0.92, 0.86), 40)
	_roll_line("", 10, Color.TRANSPARENT, 8)
	for c in CREDITS:
		_roll_line(Locale.t(String(c["key"])), 22,
			Color(0.72, 0.90, 1.0), 12)
		_roll_line(String(c["name"]), 40, Color(1.0, 0.97, 0.90), 34)
	_roll_line("", 10, Color.TRANSPARENT, 10)
	_roll_line(Locale.t("credits.thanks"), 30,
		Color(1.0, 0.85, 0.35), 24)
	# 2026-11-30（制作人）：名单最后放本次冒险的成绩单——和结算页不重复：
	# 这里只给“撞了哪类 / 历史最高 / 满分还差多少”。
	_roll_line("", 10, Color.TRANSPARENT, 26)
	_roll_line(Locale.t("credits.stats_header"), 26,
		Color(1.0, 0.85, 0.35), 16)
	# 2026-11-30（制作人）：哎哟喂 N 次 / 喝了 N 口海水，不做零失误特殊台词。
	_roll_line(Locale.t("credits.stats_ouch",
		[str(GameManager.hit_obstacle)]), 24, Color(0.92, 0.96, 1.0), 12)
	_roll_line(Locale.t("credits.stats_water",
		[str(GameManager.hit_water)]), 24, Color(0.92, 0.96, 1.0), 12)
	if GameManager.hit_oxygen > 0:
		_roll_line(Locale.t("credits.stats_oxygen",
			[str(GameManager.hit_oxygen)]), 22, Color(0.92, 0.96, 1.0), 12)
	_roll_line(Locale.t("credits.stats_best",
		[_fmt_num(maxi(GameManager.best_score, 0))]),
		24, Color(0.92, 0.96, 1.0), 12)
	var max_score: int = LevelDataScript.max_score()
	_roll_line(Locale.t("credits.stats_max", [_fmt_num(max_score),
		_fmt_num(maxi(max_score - maxi(GameManager.best_score, 0), 0))]),
		24, Color(1.0, 0.85, 0.35), 16)

	# 固定不动的返回提示（不进滚动列）。
	var hint := Label.new()
	hint.text = Locale.t("credits.skip")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color(0.85, 0.90, 0.95, 0.55))
	if Locale.heading_font != null:
		hint.add_theme_font_override("font", Locale.heading_font)
	hint.position = Vector2(0, vp.y - 64)
	hint.size = Vector2(vp.x, 40)
	layer.add_child(hint)


func _roll_line(text: String, font_size: int, col: Color,
		space_after: float = 0.0) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	if Locale.heading_font != null:
		l.add_theme_font_override("font", Locale.heading_font)
	_credits_col.add_child(l)
	if space_after > 0.5:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, space_after)
		_credits_col.add_child(gap)


## 滚动推进：整列从屏幕下缘进入，走到自己完全离开屏幕为止。
func _tick_credits_roll(delta: float) -> void:
	if _credits_col == null or _credits_view == null:
		return
	if not _credits_manual:
		_credits_t += delta
	_credits_col.reset_size()
	var vh: float = _credits_view.size.y
	var ch: float = _credits_col.size.y
	var p := clampf(_credits_t / CREDIT_ROLL_TIME, 0.0, 1.0)
	# 2026-11-30（制作人）：滚完时让“本次冒险”块留在画面里，而不是全部滚出去。
	_credits_col.position.y = lerpf(vh, vh * 0.22 - ch, p)


func _on_credits() -> void:
	_credits_t = 0.0
	_credits_manual = false
	_credits_open = true
	_focus_index = 0
	_refresh()


func _on_back_credits() -> void:
	_credits_open = false
	_focus_index = 0
	_refresh()


func _text_action(parent: Container, text: String, cb: Callable) -> Button:
	# 和主菜单同一套白色笔触选中。
	var b := Button.new()
	b.text = text
	BrushOption.apply(b, 28)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _build_quit_confirm(layer: Control) -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0.01, 0.02, 0.03, 0.72)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	var title := Label.new()
	title.text = Locale.t("quit.title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	if Locale.heading_font != null:
		title.add_theme_font_override("font", Locale.heading_font)
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	title.add_theme_color_override("font_outline_color", OPT_DARK)
	title.add_theme_constant_override("outline_size", 10)
	box.add_child(title)
	var body := Label.new()
	body.text = Locale.t("quit.body")
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", 20)
	body.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84, 0.85))
	box.add_child(body)
	box.add_child(_spacer(10))
	var cancel := _text_action(box, Locale.t("quit.no"), _close_quit_confirm)
	var yes := _text_action(box, Locale.t("quit.yes"), _on_quit_yes)
	_focusables = [cancel, yes]


func _input(event: InputEvent) -> void:
	if not BrushOption.armed and (event is InputEventMouseMotion 			or event is InputEventKey or event is InputEventMouseButton):
		BrushOption.arm()
		for b in _focusables:
			BrushOption.refresh(b)
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key: int = event.keycode
	if key == 0:
		key = event.physical_keycode
	if _quit_confirm_open:
		if key in [KEY_ESCAPE, KEY_Q, KEY_BACKSPACE]:
			_close_quit_confirm()
			get_viewport().set_input_as_handled()
		return
	if _credits_open:
		# 2026-11-28（制作人）：谢幕期间任意键返回（ESC 也行）。
		_on_back_credits()
		get_viewport().set_input_as_handled()
		return
	match key:
		KEY_L:
			Locale.toggle_language()
			get_viewport().set_input_as_handled()
		KEY_S:
			_settings_open = not _settings_open
			_refresh()
			get_viewport().set_input_as_handled()
		KEY_C:
			_on_credits()
			get_viewport().set_input_as_handled()
		KEY_Q:
			_open_quit_confirm()
			get_viewport().set_input_as_handled()
		KEY_ESCAPE, KEY_BACKSPACE:
			if _settings_open:
				_settings_open = false
				_refresh()
			else:
				_open_quit_confirm()
			get_viewport().set_input_as_handled()


func _on_language_changed(_code: String) -> void:
	_refresh()


func _refresh() -> void:
	_build_ui()


func _spacer(height: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


func _button(box: Container, text: String, cb: Callable, primary := false) -> Button:
	return _button_to(box, text, cb, primary)


func _button_to(box: Container, text: String, cb: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = text
	UiTheme.style_button(button, primary)
	button.pressed.connect(func() -> void:
		cb.call())
	box.add_child(button)
	return button


func _grab_focus() -> void:
	if _focusables.is_empty():
		return
	for b in _focusables:
		if not is_instance_valid(b) or not b.is_inside_tree():
			return
	var idx := clampi(_focus_index if not _quit_confirm_open else 0,
		0, _focusables.size() - 1)
	var target: Button = _focusables[idx]
	if target != null and is_instance_valid(target) and target.is_inside_tree():
		target.grab_focus()


func _on_start() -> void:
	if _starting:
		return
	_starting = true
	for b in _focusables:
		if is_instance_valid(b):
			b.disabled = true
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var rect := ColorRect.new()
	rect.color = Color(0.02, 0.045, 0.07, 0.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	var tw := create_tween()
	tw.tween_property(rect, "color:a", 1.0, 0.38)
	tw.tween_callback(func() -> void: GameManager.start_game_flow())


func _fade_in() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var rect := ColorRect.new()
	rect.color = Color(0.02, 0.045, 0.07, 1.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	var tw := create_tween()
	tw.tween_property(rect, "color:a", 0.0, 0.38)
	tw.tween_callback(layer.queue_free)


func _on_settings() -> void:
	_settings_open = true
	_focus_index = 0
	_refresh()


func _on_back() -> void:
	_settings_open = false
	_focus_index = 0
	_refresh()


func _open_quit_confirm() -> void:
	_quit_confirm_open = true
	_refresh()


func _close_quit_confirm() -> void:
	_quit_confirm_open = false
	_refresh()


func _on_quit_yes() -> void:
	get_tree().quit()


func _arg_after(args: PackedStringArray, flag: String, fallback: String) -> String:
	var i := args.find(flag)
	if i >= 0 and i + 1 < args.size() and not args[i + 1].begins_with("--"):
		return args[i + 1]
	return fallback


func _capture_and_quit(file_name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save_shot(file_name)
	get_tree().quit(0)


func _capture_dynamics() -> void:
	await get_tree().create_timer(0.4).timeout
	var dir := ProjectSettings.globalize_path("res://screenshots/ai_art_completion")
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 12:
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(
			dir.path_join("menu_dyn_%02d.png" % i))
		await get_tree().create_timer(0.2).timeout
	print("CAPTURE menu dynamics ", dir)
	get_tree().quit(0)


func _menu_soak() -> void:
	var start := Time.get_ticks_msec()
	var samples: Array[float] = []
	for i in 18:
		await get_tree().create_timer(10.0).timeout
		var fps := Engine.get_frames_per_second()
		samples.append(fps)
		print("MENU SOAK t=%ds fps=%.1f" % [int((Time.get_ticks_msec() - start) / 1000.0), fps])
	var mn := 9999.0
	var mx := 0.0
	var sum := 0.0
	for v in samples:
		mn = minf(mn, v)
		mx = maxf(mx, v)
		sum += v
	print("MENU SOAK min=%.1f avg=%.1f max=%.1f" % [mn, sum / float(samples.size()), mx])
	get_tree().quit(0)


func _capture_fade() -> void:
	var dir := ProjectSettings.globalize_path("res://screenshots/ai_art_completion/menu_fade")
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 10:
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(
			dir.path_join("fade_%02d.png" % i))
		await get_tree().create_timer(0.05).timeout
	print("CAPTURE menu fade ", dir)
	get_tree().quit(0)


func _capture_flow() -> void:
	await get_tree().create_timer(0.6).timeout
	GameManager.story_seen = true
	if not _focusables.is_empty() and is_instance_valid(_focusables[0]):
		_focusables[0].pressed.emit()
	else:
		_on_start()


func _save_shot(file_name: String) -> void:
	# 2026-11-26：以前传绝对路径会被 path_join 拼成 screenshots/d:/... 的怪路径，
	# 截图失败还不报错。绝对路径直接用。
	var path := file_name
	if not file_name.is_absolute_path():
		var dir := ProjectSettings.globalize_path("res://screenshots")
		DirAccess.make_dir_recursive_absolute(dir)
		path = dir.path_join(file_name)
	var image := get_viewport().get_texture().get_image()
	image.save_png(path)
	print("CAPTURE ", path)
