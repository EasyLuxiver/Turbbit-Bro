extends Control
## 开场覆盖层：黑缝、连接左屏的码头、入水水花、ESC 跳过。
## 不画角色/场景——后面就是真实的 race.tscn。

const BroPortraitScript = preload("res://scripts/ui/bro_portrait.gd")
const SURFACE := 300.0
## 制作人 2026-11-25：先「丢壳」再「壳里是兔子」，头像一律按画面里的身体走。
## 2026-11-28（制作人）：1.5 s 一句太快，玩家读不完；改成 2.6 s 一句。
## 另外「我咋变成龟壳了」这句现在是**龟壳**在说（兔子变成了壳），
## 用兔子头像作提示，和教学里「龟壳说话」的表示一致。
const DOCK_TALK := [
	{"key": "intro.dock_2", "who": "rabbit", "t": 2.40},
	{"key": "intro.dock_1", "who": "shell", "t": 5.00},
	{"key": "intro.dock_both", "who": "both", "t": 7.60},
	{"key": "intro.dock_shift", "who": "turtle", "t": 10.20},
	{"key": "intro.dock_go", "who": "rabbit", "t": 12.80},
	{"key": "intro.dock_chase", "who": "turtle", "t": 15.40},
]
## 最后一句说完马上跳水（intro_scene 的 T_TALK 结束点 8.45），板子留到 9.3 收。
const TALK_HIDE := 16.80

var race: Node
var puffs: Array = []
var t := 0.0
var open_p := 0.0
var fade := 0.0

var _skip: Label
var _talk_panel: PanelContainer
var _talk_label: Label
var _talk_rabbit: Control
var _talk_turtle: Control
var _talk_shell: TextureRect
## 2026-11-28（制作人）：兔子说话时，旁边再挂一个小乌龟头像——
## 表示“乌龟现在在兔子身体里”。谁说话用谁的头像，这个只是补充提示。
var _talk_badge: Control
var _talk_who := ""
var _sb_neutral: StyleBoxFlat
var _sb_rabbit: StyleBoxFlat
var _sb_turtle: StyleBoxFlat
var _talk_floor := -1
var _talk_key := ""
var _hint_rabbit_tex: Texture2D
## 2026-11-26（制作人）：开场巫师从左飞进、往右飞走，镜头仍往左移。
## 坐标由 intro_scene 每帧写；< -1e8 表示不画。
var wizard_world_x := -1.0e9
var wizard_world_y := 58.0
var wizard_t := 0.0
var _wizard_frames: Array[Texture2D] = []


func _ready() -> void:
	_load_wizard_frames()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_skip = Label.new()
	_skip.text = Locale.t("intro.skip")
	_skip.add_theme_font_size_override("font_size", 22)
	_skip.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	_skip.add_theme_color_override("font_outline_color", Color(0.10, 0.06, 0.03, 0.95))
	_skip.add_theme_constant_override("outline_size", 5)
	_skip.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_skip.add_theme_constant_override("shadow_offset_x", 2)
	_skip.add_theme_constant_override("shadow_offset_y", 2)
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip.visible = false  # 制作人：这段对话不允许跳过，也不显示提示
	add_child(_skip)
	_build_talk()


func _make_box(fill: Color, line: Color, width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = line
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 16
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _build_talk() -> void:
	_talk_panel = PanelContainer.new()
	# 制作人 2026-11-25：底色区分说话的人——兔子橙（发带色）、乌龟青。
	# 头像按“身体”显示，颜色按“谁在说”，两者合起来才不会认错人。
	_sb_neutral = _make_box(Color(0.985, 0.965, 0.91, 0.97),
		Color(0.18, 0.14, 0.10, 0.92), 1)
	_sb_rabbit = _make_box(Color(0.99, 0.87, 0.74, 0.98),
		Color(0.90, 0.48, 0.14, 1.0), 3)
	_sb_turtle = _make_box(Color(0.79, 0.92, 0.94, 0.98),
		Color(0.12, 0.52, 0.60, 1.0), 3)
	_talk_panel.add_theme_stylebox_override("panel", _sb_neutral)
	_talk_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk_panel.visible = false
	add_child(_talk_panel)
	_hint_rabbit_tex = load(
		"res://art_source/ui/avatars_1124/avatar_rabbit.png") as Texture2D
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_talk_panel.add_child(row)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(46, 46)
	row.add_child(holder)
	_talk_rabbit = BroPortraitScript.new()
	_talk_rabbit.role = "rabbit"
	_talk_rabbit.custom_minimum_size = Vector2(46, 46)
	_talk_rabbit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(_talk_rabbit)
	_talk_turtle = BroPortraitScript.new()
	_talk_turtle.role = "turtle"
	_talk_turtle.custom_minimum_size = Vector2(46, 46)
	_talk_turtle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(_talk_turtle)
	_talk_shell = TextureRect.new()
	_talk_shell.custom_minimum_size = Vector2(46, 46)
	_talk_shell.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_talk_shell.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_talk_shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 2026-11-28（制作人）：龟壳说的是“兔子变成壳了”，所以提示头像是兔子。
	_talk_shell.texture = load("res://art_source/ui/avatars_1124/avatar_rabbit.png") as Texture2D
	holder.add_child(_talk_shell)
	_talk_badge = BroPortraitScript.new()
	# 2026-11-28（制作人）：小标记就是“壳里的兔子”，所以它是兔子头像，
	# 兔子/龟壳说话时亮起。
	_talk_badge.role = "rabbit"
	_talk_badge.custom_minimum_size = Vector2(22, 22)
	_talk_badge.position = Vector2(26.0, 26.0)
	_talk_badge.size = Vector2(22, 22)
	holder.add_child(_talk_badge)
	_talk_label = Label.new()
	_talk_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_talk_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_talk_label.add_theme_font_size_override("font_size", 30)
	_talk_label.add_theme_color_override("font_color", Color(0.20, 0.14, 0.08))
	# 2026-11-28：统一用完整版荆南（全游戏一套字形），别再单独加载圆体子集。
	var font: Font = Locale.heading_font
	if font == null:
		font = load("res://assets/fonts/KeinannPOP-Turbbit.ttf") as Font
	if font != null:
		_talk_label.add_theme_font_override("font", font)
	_talk_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_talk_label)


func _process(delta: float) -> void:
	t += delta
	var vp := size if size.x > 1.0 else get_viewport().get_visible_rect().size
	_skip.size = Vector2(190, 34)
	# 贴近底部对话框的右上角。
	_skip.position = Vector2((vp.x + 640.0) * 0.5 - 190.0, vp.y - 164.0)
	_skip.modulate.a = 0.55 + 0.25 * absf(sin(t * 2.0))
	_update_talk(vp)
	for i in range(puffs.size() - 1, -1, -1):
		puffs[i]["age"] = float(puffs[i]["age"]) + delta
		if float(puffs[i]["age"]) > 0.55:
			puffs.remove_at(i)
	queue_redraw()


func _update_talk(vp: Vector2) -> void:
	var line: Dictionary = {}
	var idx := -1
	for i in DOCK_TALK.size():
		if t >= float(DOCK_TALK[i]["t"]):
			idx = i
			line = DOCK_TALK[i]
	if _talk_floor > idx:
		line = DOCK_TALK[mini(_talk_floor, DOCK_TALK.size() - 1)]
	if line.is_empty() or t >= TALK_HIDE:
		_talk_panel.visible = false
		return
	_talk_panel.visible = true
	# 新台词 22 字会折成两行（26 px × 2 + 边距 ≈ 84），板子给到 96 不裁字。
	_talk_panel.position = Vector2((vp.x - 760.0) * 0.5, vp.y - 172.0)
	_talk_panel.size = Vector2(760, 112)
	var who := String(line["who"])
	var key := String(line["key"])
	if who != _talk_who:
		_talk_who = who
		_talk_rabbit.visible = who in ["rabbit", "both"]
		_talk_turtle.visible = who in ["turtle", "both"]
		_talk_shell.visible = who == "shell"
		# 2026-11-29（制作人）：标记移到世界里（贴在龟壳旁），板上不再叠一个。
		_talk_badge.visible = false
		# 谁在说就用谁的底色；两人同时说是中性米色。
		_talk_panel.add_theme_stylebox_override("panel",
			_sb_rabbit if who == "rabbit" else
			_sb_turtle if who == "turtle" else _sb_neutral)
		# 异口同声：两个头像并排（兔子左、乌龟右），不再完全重叠。
		if who == "both":
			_talk_rabbit.position = Vector2(0, 4)
			_talk_rabbit.size = Vector2(32, 32)
			_talk_turtle.position = Vector2(14, 9)
			_talk_turtle.size = Vector2(32, 32)
			_pop_portrait(_talk_rabbit)
			_pop_portrait(_talk_turtle)
		else:
			_talk_rabbit.position = Vector2.ZERO
			_talk_rabbit.size = Vector2(46, 46)
			_talk_turtle.position = Vector2.ZERO
			_talk_turtle.size = Vector2(46, 46)
			_pop_portrait(_talk_rabbit if who == "rabbit" else _talk_turtle)
	# 异口同声用柔和的红色。
	_talk_label.add_theme_color_override("font_color",
		Color(0.90, 0.40, 0.36) if who == "both" else Color(0.20, 0.14, 0.08))
	if key != _talk_key:
		_talk_key = key
		_talk_label.text = Locale.t(key)
		# 空台词不占一帧：直接收起板子，避免出现一个没字的对话。
		if _talk_label.text.strip_edges() == "":
			_talk_panel.visible = false
			return


## 当前是谁在说话（台词板挂着的时候）。给 intro_scene 做“说话”的小动作。
func talk_speaker() -> String:
	if _talk_panel == null or not is_instance_valid(_talk_panel):
		return ""
	if not _talk_panel.visible:
		return ""
	return _talk_who


func _pop_portrait(p: Control) -> void:
	if p == null or not is_instance_valid(p):
		return
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2(1.12, 1.12)
	var tw := create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.18) 		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var vp := size if size.x > 1.0 else get_viewport().get_visible_rect().size
	var cam := Vector2.ZERO
	if race != null and race.camera != null:
		cam = race.camera.position
	_draw_wizard(vp, cam)
	# 2026-11-29（制作人）：只保留对话框里的那一个头像——世界里再挂一个
	# 会同时出现两个兔子。底部台词统一收进框里。
	# 黑缝
	var half: float = vp.y * 0.5 * (1.0 - open_p)
	if half > 0.5:
		draw_rect(Rect2(0, 0, vp.x, half), Color(0.01, 0.02, 0.03))
		draw_rect(Rect2(0, vp.y - half, vp.x, half), Color(0.01, 0.02, 0.03))
	# 码头：race 层已经画了（为了让角色阴影压在甲板上），overlay 只做回退。
	if race == null or not bool(race.get_meta("intro_dock", false)):
		_draw_dock(vp, cam)
	# 水花
	if race != null and race.has_meta("intro_splash"):
		_draw_splash(vp, cam, race.get_meta("intro_splash"))
	# 卡通尘土/水花
	for puff in puffs:
		_draw_puff(vp, cam, puff)
	# 第一句“我咋变成龟壳了”时，兔子头像箭头指向龟壳，说明谁变成了什么。
	if t >= 3.0 and t < 4.05 and race != null and race.turtle != null \
			and _hint_rabbit_tex != null:
		var shell := _world_to_screen(race.turtle.position, vp, cam)
		var icon := Vector2(shell.x + 42.0, shell.y - 78.0)
		draw_texture_rect(_hint_rabbit_tex,
			Rect2(icon - Vector2(20, 20), Vector2(40, 40)), false)
		var tip := shell + Vector2(12, -18)
		draw_line(icon + Vector2(-18, 12), tip,
			Color(0.20, 0.13, 0.08, 0.82), 2.0, true)
		draw_colored_polygon(PackedVector2Array([
			tip, tip + Vector2(-12, -5), tip + Vector2(-9, 6),
		]), Color(0.20, 0.13, 0.08, 0.82))
	# 漫画药水 → 分镜的衔接：开场 0.9 s 的紫色药水闪光/液滴。
	if t < 0.9:
		var a := 1.0 - t / 0.9
		for i in 8:
			var px := vp.x * 0.5 + cos(float(i) * 1.7) * (40.0 + i * 14.0)
			var py := vp.y * 0.24 + sin(float(i) * 2.1) * (26.0 + i * 9.0)
			draw_circle(Vector2(px, py), 4.0 + float(i % 3) * 2.0,
				Color(0.58, 0.38, 0.92, 0.42 * a))
		draw_circle(Vector2(vp.x * 0.5, vp.y * 0.22), 42.0,
			Color(0.88, 0.72, 1.0, 0.10 * a))
	# 末尾淡出
	if fade > 0.0:
		draw_rect(Rect2(0, 0, vp.x, vp.y), Color(0, 0, 0, clampf(fade, 0.0, 1.0)))


func _draw_puff(vp: Vector2, cam: Vector2, puff: Dictionary) -> void:
	var age := float(puff.get("age", 0.0))
	var k := clampf(age / 0.45, 0.0, 1.0)
	if k >= 1.0:
		return
	var p := _world_to_screen(puff.get("pos", Vector2.ZERO), vp, cam)
	if String(puff.get("kind", "dust")) == "splash":
		for i in 5:
			var a2 := -PI * 0.15 - i * 0.28
			draw_circle(p + Vector2(cos(a2), sin(a2)) * (14.0 + k * 46.0),
				3.5 * (1.0 - k), Color(0.85, 0.97, 1.0, 0.8 * (1.0 - k)))
		return
	# 角色脚下扬尘：暖奶油/木色小烟团，跟着脚底往外散，不用灰白大圆点。
	var heavy := String(puff.get("kind", "dust")) == "dust_turtle"
	var base := Color(0.72, 0.62, 0.46, 1.0) if heavy \
		else Color(0.88, 0.80, 0.63, 1.0)
	var spread := 30.0 if heavy else 22.0
	for i in 4:
		var a := -PI * 0.75 + float(i) * 0.38
		var d := (8.0 if heavy else 6.0) + k * spread
		var r := (6.5 if heavy else 4.5) * (1.0 - k * 0.7)
		draw_circle(p + Vector2(cos(a), sin(a) * 0.55) * d, r,
			Color(base.r, base.g, base.b, (0.52 if heavy else 0.62) * (1.0 - k)))
	# 少量深色颗粒，读作“木屑/沙粒”，和角色的粗线同族。
	for i in 3:
		var aa := -PI * 0.5 + float(i) * 0.5 + k * 0.6
		var dd := 4.0 + k * (18.0 if heavy else 14.0)
		draw_circle(p + Vector2(cos(aa), sin(aa) * 0.5) * dd, 1.4,
			Color(0.36, 0.27, 0.17, 0.45 * (1.0 - k)))


## 2026-11-29（制作人）：贴着龟壳的兔子小标记——只要兔子（或壳代兔子）在说话
## 就亮着，整段开场都在，不再只闪一下。
func _draw_shell_badge(vp: Vector2, cam: Vector2) -> void:
	if race == null or race.turtle == null or _talk_shell == null:
		return
	if _talk_who != "rabbit" and _talk_who != "shell":
		return
	if _talk_panel == null or not _talk_panel.visible:
		return
	if _talk_shell.texture == null:
		return
	var p := _world_to_screen(race.turtle.position + Vector2(46.0, -58.0), vp, cam)
	var s := 30.0
	draw_circle(p, s * 0.62, Color(0.03, 0.06, 0.09, 0.55))
	draw_texture_rect(_talk_shell.texture,
		Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), false)


func _world_to_screen(p: Vector2, vp: Vector2, cam: Vector2) -> Vector2:
	return p - cam + vp * 0.5


func _draw_dock(vp: Vector2, cam: Vector2) -> void:
	# 一整条实心甲板：不切木板缝、不按屏幕重新排桩，平移时不会“一节一节长”。
	var start := 400.0
	var left_world := start - 4000.0
	var right_world := start - 10.0
	var top := SURFACE - 70.0
	var p0 := _world_to_screen(Vector2(left_world, top), vp, cam)
	var p1 := _world_to_screen(Vector2(right_world, top), vp, cam)
	var w := p1.x - p0.x
	if w <= 0.0:
		return
	var wood := Color(0.42, 0.33, 0.22)
	var dark := Color(0.30, 0.23, 0.15)
	# 甲板（实心一条）
	draw_rect(Rect2(p0.x, p0.y, w, 18.0), wood)
	draw_rect(Rect2(p0.x, p0.y + 18.0, w, 8.0), dark)
	# 外侧护栏（同样一条）
	draw_rect(Rect2(p0.x, p0.y - 12.0, w, 6.0), wood)
	# 木桩：按世界坐标固定，不跟着屏幕重排
	var wx := -3600.0
	while wx < start - 20.0:
		var sp := _world_to_screen(Vector2(wx, top), vp, cam)
		if sp.x > -40.0 and sp.x < vp.x + 40.0:
			draw_rect(Rect2(sp.x, sp.y + 26.0, 12.0, 170.0), dark)
			draw_rect(Rect2(sp.x - 5.0, sp.y + 26.0, 22.0, 6.0), wood)
			draw_rect(Rect2(sp.x, sp.y - 12.0, 6.0, 12.0), dark)
		wx += 110.0


func _draw_splash(vp: Vector2, cam: Vector2, data: Dictionary) -> void:
	var age := float(data.get("age", 0.0))
	var p0: Vector2 = data.get("pos", Vector2.ZERO)
	var p := _world_to_screen(p0, vp, cam)
	var k := clampf(age / 0.45, 0.0, 1.0)
	if k >= 1.0:
		return
	for i in 7:
		var a := -PI * 0.1 - i * 0.2
		var d := 12.0 + k * 54.0
		draw_circle(p + Vector2(cos(a), sin(a)) * d, 3.6 * (1.0 - k),
			Color(0.85, 0.97, 1.0, 0.8 * (1.0 - k)))
	draw_arc(p, 20.0 + k * 40.0, PI, TAU, 18, Color(0.85, 0.97, 1.0, 0.6 * (1.0 - k)), 2.0)


## 巫师 8 帧：走运行时加载（新图还没进导入缓存时 preload 会解析失败）。
func _load_wizard_frames() -> void:
	_wizard_frames.clear()
	for i in 8:
		var path := "res://assets/art/wizard/wiz_%02d.png" % i
		var tex := load(path) as Texture2D
		if tex == null:
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			if img == null:
				continue
			tex = ImageTexture.create_from_image(img)
		_wizard_frames.append(tex)


## 10 fps 循环；世界坐标 → 屏幕坐标，跟着相机走（所以镜头左移时他相对更快地飞走）。
func _draw_wizard(vp: Vector2, cam: Vector2) -> void:
	if wizard_world_x < -1.0e8 or _wizard_frames.is_empty():
		return
	var p := _world_to_screen(Vector2(wizard_world_x, wizard_world_y), vp, cam)
	var idx := int(wizard_t * 10.0) % _wizard_frames.size()
	var tex: Texture2D = _wizard_frames[idx]
	var w := 320.0
	var h := w * float(tex.get_height()) / float(tex.get_width())
	if p.x < -w or p.x > vp.x + w:
		return
	draw_texture_rect(tex, Rect2(p.x - w * 0.5, p.y - h * 0.5, w, h), false)
