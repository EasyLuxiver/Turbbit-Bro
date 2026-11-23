extends Control
## 开场连环画：三格 16:9 原画 + 下方独立对白区（头像/纸面/台词）。
## 原画上不叠任何对白 UI；任意键/鼠标下一格，K 跳过全部；自动 7 s 一格。
## 首次流程：漫画 → 黑场魔法爆裂 → 开场动画 → 教学；之后启动走菜单。

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const CutoutRigScene = preload("res://scenes/cutout_rig.tscn")
const BroPortraitScript = preload("res://scripts/ui/bro_portrait.gd")
## 7 s/格：足够读完一格原画和下方两行对白；任意键/K 可提前翻。
const PANEL_TIME := 7.0
const PANELS := 3
const NARR := ["comic.1.narr", "", ""]

var _panel := 0
var _t := 0.0
var _done := false
var _dialog: PanelContainer
var _dialog_rows: Array = []
var _shell_tex: Texture2D
var _skip: Label
var _index: Label
var _root: Control
var _flash := 0.0
var _capture_mode := false
var _island_tex: Texture2D
var _magician_tex: Texture2D
var _comic_stage_tex: Texture2D
var _comic_beach_tex: Texture2D
var _comic_third_tex: Texture2D
## 2026-11-21：格子之间加 0.42 s 的压黑过渡；最后淡出再进主菜单。
const TRANS_TIME := 0.55
## 最后压黑后停一下：魔法爆裂 + 药水砸中的暗示，再进主菜单。
const FINISH_HOLD := 0.78
var _trans_t := 1.0
var _pending := -1
var _finishing := false
var _finish_hold := 0.0
var _magic_burst_played := false
## 三格共用一套正式拆件角色；不再用程序白团/绿圆代表主角。
var _comic_rig: Node2D


func _ready() -> void:
	# 第二次启动：主线已看完，直接进主菜单；中途退出则按已保存的进度续播。
	# 取证/强制预览参数不受存档影响。
	var args := OS.get_cmdline_user_args()
	var forced := args.has("--capture") or args.has("--capture-transition") \
		or args.has("--force-story")
	if not forced:
		# _ready 里不能直接切场景：父节点正在加子节点，remove_child 会被引擎拒绝。
		if GameManager.story_flow_done:
			GameManager.go_to_menu.call_deferred()
			return
		if GameManager.story_seen:
			GameManager.start_game_flow.call_deferred()
			return
	MusicManager.play("comic")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	# 2026-11-21：开场第一格改成 ComfyUI 生成的海岛海面。
	_island_tex = load("res://art_source/scene/generated/z1_islands_333333.png") as Texture2D
	if _island_tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(
			"res://art_source/scene/generated/z1_islands_333333.png"))
		if img != null:
			_island_tex = ImageTexture.create_from_image(img)
	_magician_tex = load("res://art_source/scene/generated/comic_magician.png") as Texture2D
	if _magician_tex == null:
		var mag_img := Image.load_from_file(ProjectSettings.globalize_path(
			"res://art_source/scene/generated/comic_magician.png"))
		if mag_img != null:
			_magician_tex = ImageTexture.create_from_image(mag_img)
	_comic_stage_tex = load("res://art_source/scene/generated/comic_stage.jpg") as Texture2D
	_comic_beach_tex = load("res://art_source/scene/generated/comic_beach.jpg") as Texture2D
	_comic_third_tex = load("res://art_source/scene/generated/comic_third.jpg") as Texture2D
	Locale.language_changed.connect(_on_locale_changed)
	resized.connect(_layout)
	_layout()
	_set_panel(0)
	if "--capture" in OS.get_cmdline_user_args():
		_capture_mode = true
		_capture.call_deferred()
	elif "--capture-transition" in OS.get_cmdline_user_args():
		_capture_transition.call_deferred()


func _process(delta: float) -> void:
	if _capture_mode:
		return
	# 压黑完成后保持几拍：等爆裂声和“被药水砸中”的余韵过去，再进主菜单。
	if _finishing and _trans_t >= 1.0:
		_root.modulate = Color(1, 1, 1, 0.0)
		_finish_hold += delta
		queue_redraw()
		if _finish_hold >= FINISH_HOLD:
			# 首次流程：漫画 → 开场动画 → 教学；后续启动才由菜单进入。
			GameManager.start_game_flow()
		return
	if _trans_t < 1.0:
		_trans_t = minf(1.0, _trans_t + delta / TRANS_TIME)
		if _trans_t >= 0.5 and _pending >= 0:
			_set_panel(_pending)
			_pending = -1
		var fade := _fade_amount()
		_root.modulate = Color(1, 1, 1, 1.0 - fade)
		queue_redraw()
		if _trans_t >= 0.5 and _finishing and not _magic_burst_played:
			_magic_burst_played = true
			# 现有音效拼出“魔法爆裂 + 砸中”，不引入新音频资产。
			AudioManager.play("shift", -2.0, true)
			AudioManager.play("hit_hard", -4.0, true)
		if _trans_t >= 1.0:
			_root.modulate = Color(1, 1, 1, 0.0) if _finishing else Color.WHITE
		return
	if _done:
		return
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	if _panel in [3, 4, 5]:
		queue_redraw()
	if _t >= PANEL_TIME:
		_advance()


## 过渡压黑量：0 → 1 → 0。
func _fade_amount() -> float:
	if _trans_t >= 1.0:
		return 0.0
	var raw := 1.0 - absf(2.0 * _trans_t - 1.0)
	return raw * raw * (3.0 - 2.0 * raw)


func _input(event: InputEvent) -> void:
	if _done or _capture_mode:
		return
	var pressed := false
	var skip_all := false
	if event is InputEventKey and event.pressed and not event.echo:
		pressed = true
		skip_all = event.physical_keycode == KEY_K or event.keycode == KEY_K
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = true
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	if _trans_t < 1.0:
		return
	if skip_all:
		_finish()
	else:
		_advance()


func _advance() -> void:
	if _trans_t < 1.0:
		return
	if _panel >= PANELS - 1:
		_finish()
		return
	_pending = _panel + 1
	_trans_t = 0.0
	_t = 0.0


func _finish() -> void:
	if _done:
		return
	_done = true
	GameManager.story_seen = true
	GameManager.save_story()
	# 先压黑再换场；首次流程直接进开场动画，不插入主菜单。
	_finishing = true
	_trans_t = 0.0
	_finish_hold = 0.0
	_magic_burst_played = false


func _build() -> void:
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 正式拆件角色（和比赛/主菜单同一套），只作为缺图时的兜底。
	_comic_rig = CutoutRigScene.instantiate()
	_comic_rig.race = null
	_comic_rig.show_turtle = true
	_comic_rig.show_rabbit = true
	_comic_rig.scale = Vector2(1.35, 1.35)
	_root.add_child(_comic_rig)

	# 下方独立对白区：纸色 + 细墨线 + 说话者头像；绝不覆盖原画。
	_dialog = PanelContainer.new()
	_dialog.add_theme_stylebox_override("panel", _dialog_style())
	_root.add_child(_dialog)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 4)
	_dialog.add_child(outer)
	for i in 2:
		outer.add_child(_make_dialog_row())
	# 台词行按自然高度贴顶；剩余空间交给弹簧，页脚落到底。
	# 单行旁白（第一格）因此出现在第一行，而不是被撑到框中间/底部。
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(spacer)
	var footer := HBoxContainer.new()
	footer.size_flags_vertical = Control.SIZE_SHRINK_END
	footer.add_theme_constant_override("separation", 10)
	outer.add_child(footer)
	_skip = UiTheme.make_label("", 16, Color(0.30, 0.20, 0.10))
	_skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_skip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(_skip)
	_index = UiTheme.make_label("", 16, Color(0.30, 0.20, 0.10))
	_index.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_index.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(_index)
	# 完整 Noto 子集，避免 Web/桌面缺字。
	var body_font := load("res://assets/fonts/NotoSansSC-Turbbit.otf") as Font
	if body_font != null:
		for row in _dialog_rows:
			row["label"].add_theme_font_override("font", body_font)
		_skip.add_theme_font_override("font", body_font)
		_index.add_theme_font_override("font", body_font)
	_shell_tex = load("res://art_source/ui/crops_v2/tutorial_shell.png") as Texture2D
	for row in _dialog_rows:
		row["shell"].texture = _shell_tex


func _make_dialog_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_theme_constant_override("separation", 14)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(56, 56)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(holder)
	var rabbit = BroPortraitScript.new()
	rabbit.role = "rabbit"
	rabbit.custom_minimum_size = Vector2(56, 56)
	rabbit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(rabbit)
	var turtle = BroPortraitScript.new()
	turtle.role = "turtle"
	turtle.custom_minimum_size = Vector2(56, 56)
	turtle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(turtle)
	var shell := TextureRect.new()
	shell.custom_minimum_size = Vector2(56, 56)
	shell.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shell.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(shell)
	var label := UiTheme.make_label("", 22, Color(0.22, 0.15, 0.09))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_dialog_rows.append({"row": row, "holder": holder, "rabbit": rabbit,
		"turtle": turtle, "shell": shell, "label": label})
	return row


func _dialog_style() -> StyleBox:
	# 干净纸面：纯色底 + 一细墨线，不再贴纸纹/图片，不再做圆角卡片。
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(0.985, 0.965, 0.91, 0.99)
	flat.border_color = Color(0.18, 0.14, 0.10, 0.92)
	flat.set_border_width_all(1)
	flat.set_corner_radius_all(0)
	flat.content_margin_left = 20
	flat.content_margin_right = 20
	flat.content_margin_top = 10
	flat.content_margin_bottom = 8
	return flat


func _layout() -> void:
	var vp := size if size.x > 1.0 else get_viewport_rect().size
	var panel := _panel_rect(vp)
	var dlg := _dialog_rect(vp)
	_dialog.position = dlg.position
	_dialog.size = dlg.size
	var avatar := 56.0 if vp.y >= 800.0 else 46.0
	var font_size := 23 if vp.y >= 800.0 else 19
	for row in _dialog_rows:
		row["holder"].custom_minimum_size = Vector2(avatar, avatar)
		row["rabbit"].custom_minimum_size = Vector2(avatar, avatar)
		row["turtle"].custom_minimum_size = Vector2(avatar, avatar)
		row["shell"].custom_minimum_size = Vector2(avatar, avatar)
		row["label"].add_theme_font_size_override("font_size", font_size)
	_skip.add_theme_font_size_override("font_size", 17 if vp.y >= 800.0 else 15)
	_index.add_theme_font_size_override("font_size", 17 if vp.y >= 800.0 else 15)
	_place_rig(vp)
	queue_redraw()


func _panel_rect(vp: Vector2) -> Rect2:
	# 上方原画：严格 16:9，占视口约 68%，不叠任何对白 UI。
	var h := vp.y * 0.68
	var w := h * 16.0 / 9.0
	if w > vp.x * 0.90:
		w = vp.x * 0.90
		h = w * 9.0 / 16.0
	return Rect2((vp.x - w) * 0.5, vp.y * 0.035, w, h)


func _dialog_rect(vp: Vector2) -> Rect2:
	var panel := _panel_rect(vp)
	var top := panel.end.y + vp.y * 0.022
	# 对白区严格跟原画同宽；两侧由背景留黑，不允许超出画面长度。
	return Rect2(panel.position.x, top, panel.size.x, vp.y * 0.96 - top)


func _place_rig(vp: Vector2) -> void:
	if _comic_rig == null or not is_instance_valid(_comic_rig):
		return
	var panel := _panel_rect(vp)
	var x_frac: float = [0.48, 0.31, 0.41][clampi(_panel, 0, 2)]
	var target := panel.position + Vector2(panel.size.x * x_frac,
		panel.size.y * 0.82)
	_comic_rig.position = target - Vector2(330.0, 470.0) * 0.40 * 1.35


func _set_panel(i: int) -> void:
	_panel = i
	_t = 0.0
	var lines: Array = []
	var speakers: Array = []
	if i == 0:
		lines = [Locale.t(NARR[0])]
		speakers = ["narration"]
	else:
		var text := Locale.t("comic.%d.combo" % (i + 1))
		lines = text.split("\n")
		speakers = ["turtle", "rabbit"]
	_set_dialog(lines, speakers)
	_skip.text = Locale.t("comic.skip_next")
	_index.text = "%d / %d" % [i + 1, PANELS]
	var vp := size if size.x > 1.0 else get_viewport_rect().size
	var has_image := (i == 0 and _comic_stage_tex != null) \
		or (i == 1 and _comic_beach_tex != null) \
		or (i == 2 and _comic_third_tex != null)
	if _comic_rig != null:
		_comic_rig.visible = not has_image
	_place_rig(vp)
	queue_redraw()


func _set_dialog(lines: Array, speakers: Array) -> void:
	for idx in _dialog_rows.size():
		var row: Dictionary = _dialog_rows[idx]
		var visible_row := idx < lines.size() and String(lines[idx]).strip_edges() != ""
		row["row"].visible = visible_row
		if not visible_row:
			continue
		var speaker := String(speakers[idx]) if idx < speakers.size() else "narration"
		row["holder"].visible = speaker != "narration"
		row["rabbit"].visible = speaker == "rabbit"
		row["turtle"].visible = speaker == "turtle"
		row["shell"].visible = speaker == "shell"
		var line := String(lines[idx]).strip_edges()
		# 对白区只留台词，不重复说话者名字；中文引号也去掉。
		line = line.replace("“", "").replace("”", "")
		row["label"].text = line


func _on_locale_changed(_c: String) -> void:
	_set_panel(_panel)


## 原画轻微推镜：第一格从 1.06 倍缓慢落到 1.0，其他格只做 1.02→1.0。
## 用源图裁切实现，不越出 16:9 画框，也不在原画上叠 UI。
func _draw_panel_image(tex: Texture2D, panel: Rect2) -> void:
	var p := clampf(_t / 2.4, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - p, 3.0)
	var zoom := lerpf(1.06, 1.0, eased) if _panel == 0 else lerpf(1.02, 1.0, eased)
	var sw := float(tex.get_width()) / zoom
	var sh := float(tex.get_height()) / zoom
	var sx := (float(tex.get_width()) - sw) * 0.5
	var sy := (float(tex.get_height()) - sh) * 0.5
	if _panel == 0:
		sx += (1.0 - eased) * float(tex.get_width()) * 0.018
	draw_texture_rect_region(tex, panel, Rect2(sx, sy, sw, sh), Color.WHITE, false)


func _draw() -> void:
	var vp := size if size.x > 1.0 else get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.045, 0.07))
	var panel := _panel_rect(vp)
	draw_rect(panel, Color(0.07, 0.13, 0.18))
	draw_rect(panel, Color(0.35, 0.72, 0.86, 0.55), false, 3.0)
	match _panel:
		0:
			if _comic_stage_tex != null:
				_draw_panel_image(_comic_stage_tex, panel)
			else:
				# 赛后：两人成了好朋友、明星搭档。背景用 ComfyUI 生成的海岛海面。
				_draw_island_panel(panel)
				for i in 18:
					var fx := fmod(i * 0.137, 1.0)
					var fy := 0.10 + fmod(i * 0.271, 0.46)
					draw_circle(panel.position + Vector2(panel.size.x * fx, panel.size.y * fy),
						4.0, Color(1.0, 0.86, 0.4, 0.75))
				draw_string(ThemeDB.fallback_font, Vector2(panel.position.x + panel.size.x * 0.44,
					panel.position.y + panel.size.y * 0.24), "BRO!",
					HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(1.0, 0.9, 0.5))
		1:
			if _comic_beach_tex != null:
				_draw_panel_image(_comic_beach_tex, panel)
			else:
				# 海边甜品摊：蛋糕、冰淇淋、饮料。
				_draw_island_panel(panel)
				var table := panel.position + Vector2(panel.size.x * 0.52, panel.size.y * 0.86)
				_draw_table(table, 1.0)
				_draw_cake(table + Vector2(-46, -30), 0.8)
				_draw_icecream(table + Vector2(28, -36), 0.95)
				_draw_cup(table + Vector2(74, -24), 0.9)
		2:
			if _comic_third_tex != null:
				_draw_panel_image(_comic_third_tex, panel)
			else:
				# 漫画3缺失时的程序兜底：魔法师掠过，药水瓶正落向龟兔。
				_draw_island_panel(panel)
				var mag := panel.position + Vector2(panel.size.x * 0.74, panel.size.y * 0.32)
				if _magician_tex != null:
					var mh := 280.0
					var mw := mh * float(_magician_tex.get_width()) \
						/ float(_magician_tex.get_height())
					draw_texture_rect(_magician_tex, Rect2(
						mag.x - mw * 0.5, panel.position.y + panel.size.y * 0.58 - mh,
						mw, mh), false)
				else:
					_draw_magician(mag, 1.1)
				for i in 5:
					draw_line(mag + Vector2(-58 - i * 12, 24 + i * 4) * 1.0,
						mag + Vector2(-92 - i * 12, 24 + i * 4),
						Color(0.75, 0.95, 1.0, 0.45 - i * 0.06), 3.0)
				var pot := panel.position + Vector2(panel.size.x * 0.50, panel.size.y * 0.42)
				_draw_potion(pot, 1.0)
				for i in 5:
					draw_circle(pot + Vector2(20 + i * 12, -16 - i * 10), 2.5,
						Color(0.7, 1.0, 1.0, 0.45 - i * 0.06))
				draw_line(pot + Vector2(-2, 30), panel.position + Vector2(panel.size.x * 0.50,
					panel.size.y * 0.62), Color(1.0, 0.9, 0.4, 0.45), 2.0)
				draw_string(ThemeDB.fallback_font, panel.position + Vector2(panel.size.x * 0.40,
					panel.size.y * 0.58), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(1.0, 0.9, 0.45))
				draw_string(ThemeDB.fallback_font, panel.position + Vector2(panel.size.x * 0.58,
					panel.size.y * 0.60), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(1.0, 0.9, 0.45))
	# 页码/翻页提示已移入下方对白区右下角，原画区域不再叠任何 UI。
	# 过渡压黑：整张画压到背景色，再换下一格；标签由 _root.modulate 同步淡出。
	var fade := _fade_amount()
	if fade > 0.001:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.045, 0.07, fade))
	# _trans_t 到 1 后 fade 归零，但收尾要停在全黑；这里补一层不透明黑。
	if _finishing and _trans_t >= 1.0:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.045, 0.07))



func _draw_cup(p: Vector2, s: float) -> void:
	var ink := Color(0.24, 0.14, 0.08, 0.9)
	draw_rect(Rect2(p + Vector2(-13, -20) * s, Vector2(26, 40) * s),
		Color(0.9, 0.92, 0.88, 0.9))
	draw_rect(Rect2(p + Vector2(-13, 0) * s, Vector2(26, 20) * s),
		Color(0.95, 0.55, 0.35, 0.9))
	draw_rect(Rect2(p + Vector2(-13, -20) * s, Vector2(26, 40) * s), ink, false, 2.0 * s)
	draw_line(p + Vector2(8, -30) * s, p + Vector2(14, -52) * s,
		Color(0.95, 0.85, 0.4), 4.0)

## 三格共用的海岛背景：ComfyUI 图 + 底部沙滩。
func _draw_island_panel(panel: Rect2) -> void:
	if _island_tex != null:
		draw_texture_rect_region(_island_tex, panel,
			Rect2(0, 0, 1536, 700), Color(1, 1, 1, 1))
		draw_rect(Rect2(panel.position.x, panel.end.y - panel.size.y * 0.16,
			panel.size.x, panel.size.y * 0.16), Color(0.88, 0.76, 0.54))
	else:
		_draw_beach(panel)


func _draw_beach(panel: Rect2) -> void:
	_draw_sky(panel)
	draw_rect(Rect2(panel.position.x, panel.position.y + panel.size.y * 0.76,
		panel.size.x, panel.size.y * 0.24), Color(0.72, 0.62, 0.42))
	draw_line(Vector2(panel.position.x, panel.position.y + panel.size.y * 0.76),
		Vector2(panel.end.x, panel.position.y + panel.size.y * 0.76),
		Color(0.9, 0.8, 0.55, 0.6), 3.0)


func _draw_table(p: Vector2, s: float) -> void:
	var ink := Color(0.24, 0.14, 0.08, 0.9)
	draw_rect(Rect2(p + Vector2(-90, -6) * s, Vector2(180, 14) * s),
		Color(0.55, 0.38, 0.22))
	draw_rect(Rect2(p + Vector2(-74, 8) * s, Vector2(10, 60) * s),
		Color(0.42, 0.28, 0.16))
	draw_rect(Rect2(p + Vector2(64, 8) * s, Vector2(10, 60) * s),
		Color(0.42, 0.28, 0.16))
	draw_rect(Rect2(p + Vector2(-90, -6) * s, Vector2(180, 14) * s), ink, false, 2.2 * s)
	draw_rect(Rect2(p + Vector2(-74, 8) * s, Vector2(10, 60) * s), ink, false, 2.0 * s)
	draw_rect(Rect2(p + Vector2(64, 8) * s, Vector2(10, 60) * s), ink, false, 2.0 * s)


func _draw_icecream(p: Vector2, s: float) -> void:
	var ink := Color(0.24, 0.14, 0.08, 0.9)
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(-16, 0) * s, p + Vector2(16, 0) * s, p + Vector2(0, 44) * s,
	]), Color(0.85, 0.65, 0.35))
	draw_polyline(PackedVector2Array([
		p + Vector2(-16, 0) * s, p + Vector2(0, 44) * s,
		p + Vector2(16, 0) * s]), ink, 2.0 * s)
	draw_circle(p + Vector2(0, -8) * s, 18 * s, Color(0.98, 0.82, 0.72))
	draw_circle(p + Vector2(0, -24) * s, 14 * s, Color(0.95, 0.55, 0.55))
	draw_circle(p + Vector2(0, -34) * s, 8 * s, Color(0.55, 0.85, 0.45))
	draw_arc(p + Vector2(0, -8) * s, 18 * s, 0, TAU, 24, ink, 2.0 * s)
	draw_arc(p + Vector2(0, -24) * s, 14 * s, 0, TAU, 20, ink, 1.8 * s)
	draw_arc(p + Vector2(0, -34) * s, 8 * s, 0, TAU, 16, ink, 1.6 * s)


func _draw_magician(p: Vector2, s: float) -> void:
	_draw_carpet(p + Vector2(0, 46) * s, 1.0)
	var robe := Color(0.35, 0.30, 0.62)
	var skin := Color(0.95, 0.78, 0.58)
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(-34, 40) * s, p + Vector2(34, 40) * s,
		p + Vector2(16, -18) * s, p + Vector2(-16, -18) * s,
	]), robe)
	draw_circle(p + Vector2(0, -32) * s, 20 * s, skin)
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(-34, -42) * s, p + Vector2(34, -42) * s, p + Vector2(0, -94) * s,
	]), Color(0.22, 0.18, 0.42))
	draw_rect(Rect2(p + Vector2(-38, -46) * s, Vector2(76, 8) * s),
		Color(0.18, 0.14, 0.34))
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(-14, -22) * s, p + Vector2(0, 4) * s, p + Vector2(14, -22) * s,
	]), Color(0.92, 0.92, 0.9))
	draw_circle(p + Vector2(-6, -34) * s, 2.6 * s, Color(0.1, 0.1, 0.12))
	draw_circle(p + Vector2(6, -34) * s, 2.6 * s, Color(0.1, 0.1, 0.12))


func _draw_carpet(p: Vector2, s: float) -> void:
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(-72, -8) * s, p + Vector2(-54, -18) * s, p + Vector2(62, -12) * s,
		p + Vector2(76, 0) * s, p + Vector2(58, 12) * s, p + Vector2(-58, 10) * s,
	]), Color(0.72, 0.22, 0.24))
	for i in 6:
		var x := -50 + i * 20
		draw_line(p + Vector2(x, 8) * s, p + Vector2(x + 4, 18) * s,
			Color(0.95, 0.78, 0.35), 3 * s)


func _draw_potion(p: Vector2, s: float) -> void:
	# 圆底药瓶：玻璃轮廓 + 紫色药液 + 木塞 + 高光，和拆件角色同一套粗墨线。
	var glass := Color(0.78, 0.94, 0.96, 0.92)
	var liquid := Color(0.56, 0.32, 0.92)
	var ink := Color(0.16, 0.08, 0.18, 0.95)
	draw_circle(p + Vector2(0, 8) * s, 18 * s, glass)
	draw_circle(p + Vector2(0, 10) * s, 13 * s, liquid)
	draw_arc(p + Vector2(0, 8) * s, 18 * s, 0, TAU, 28, ink, 2.4 * s)
	draw_rect(Rect2(p + Vector2(-6, -14) * s, Vector2(12, 18) * s), glass)
	draw_rect(Rect2(p + Vector2(-6, -14) * s, Vector2(12, 18) * s), ink, false, 2.0 * s)
	draw_rect(Rect2(p + Vector2(-8, -20) * s, Vector2(16, 7) * s),
		Color(0.55, 0.37, 0.20))
	draw_rect(Rect2(p + Vector2(-8, -20) * s, Vector2(16, 7) * s), ink, false, 1.8 * s)
	draw_arc(p + Vector2(-5, 2) * s, 8 * s, PI * 1.05, PI * 1.55, 8,
		Color(1, 1, 1, 0.85), 2.2 * s)
	draw_circle(p + Vector2(7, 12) * s, 2.2 * s, Color(0.88, 0.78, 1.0, 0.9))
	draw_circle(p + Vector2(-7, 16) * s, 1.6 * s, Color(0.88, 0.78, 1.0, 0.8))
	draw_circle(p + Vector2(0, -24) * s, 3 * s, Color(1.0, 0.9, 0.4))


func _draw_burst(p: Vector2, s: float) -> void:
	for r in [24, 42, 62]:
		draw_arc(p, r * s, 0, TAU, 28, Color(0.65, 1.0, 1.0, 0.55), 3 * s)
	for i in 8:
		var a := i * TAU / 8.0
		draw_line(p + Vector2(cos(a), sin(a)) * 20 * s,
			p + Vector2(cos(a), sin(a)) * 76 * s, Color(0.7, 0.95, 1.0, 0.45), 3 * s)


func _draw_shell_face(p: Vector2, s: float) -> void:
	draw_circle(p, 38 * s, Color(0.18, 0.42, 0.2))
	draw_arc(p, 38 * s, 0, TAU, 28, Color(0.55, 0.85, 0.4), 3 * s)
	draw_arc(p, 24 * s, 0, TAU, 24, Color(0.55, 0.85, 0.4), 2 * s)
	for i in 4:
		var a := i * PI * 0.5 + 0.3
		draw_line(p, p + Vector2(cos(a), sin(a)) * 30 * s,
			Color(0.1, 0.25, 0.12), 2 * s)
	draw_circle(p + Vector2(-12, -4) * s, 4 * s, Color(1, 1, 1))
	draw_circle(p + Vector2(12, -4) * s, 4 * s, Color(1, 1, 1))
	draw_circle(p + Vector2(-11, -4) * s, 2 * s, Color(0.08, 0.1, 0.1))
	draw_circle(p + Vector2(13, -4) * s, 2 * s, Color(0.08, 0.1, 0.1))
	draw_arc(p + Vector2(0, 1) * s, 14 * s, 0.25 * PI, 0.75 * PI, 10,
		Color(0.08, 0.12, 0.1), 2 * s)


func _draw_ghost_rabbit(p: Vector2, s: float) -> void:
	var c := Color(0.95, 0.97, 1.0, 0.45)
	draw_circle(p, 22 * s, c)
	draw_line(p + Vector2(-8, -16) * s, p + Vector2(-12, -46) * s, c, 8 * s)
	draw_line(p + Vector2(6, -16) * s, p + Vector2(10, -44) * s, c, 8 * s)
	draw_circle(p + Vector2(-6, -2) * s, 3 * s, Color(0.35, 0.55, 0.65, 0.8))
	draw_circle(p + Vector2(6, -2) * s, 3 * s, Color(0.35, 0.55, 0.65, 0.8))


func _draw_sky(panel: Rect2) -> void:
	draw_rect(panel, Color(0.32, 0.56, 0.68))
	draw_rect(Rect2(panel.position.x, panel.position.y + panel.size.y * 0.62,
		panel.size.x, panel.size.y * 0.38), Color(0.06, 0.28, 0.36))
	draw_line(Vector2(panel.position.x, panel.position.y + panel.size.y * 0.62),
		Vector2(panel.end.x, panel.position.y + panel.size.y * 0.62),
		Color(0.75, 0.95, 1.0, 0.7), 3.0)


func _draw_track(panel: Rect2) -> void:
	_draw_sky(panel)
	draw_rect(Rect2(panel.position.x, panel.position.y + panel.size.y * 0.80,
		panel.size.x, panel.size.y * 0.20), Color(0.62, 0.52, 0.34))
	for i in 8:
		var x := panel.position.x + panel.size.x * float(i) / 8.0
		draw_line(Vector2(x, panel.position.y + panel.size.y * 0.80),
			Vector2(x + 30, panel.position.y + panel.size.y * 0.80),
			Color(0.9, 0.8, 0.55, 0.5), 3.0)


func _draw_finish(panel: Rect2) -> void:
	var x := panel.position.x + panel.size.x * 0.86
	draw_line(Vector2(x, panel.position.y + 40), Vector2(x, panel.position.y + panel.size.y * 0.80),
		Color(1, 1, 1), 6.0)
	for i in 8:
		var y := panel.position.y + 40 + i * 16
		draw_rect(Rect2(x - 20, y, 20, 8), Color(0.9, 0.9, 0.9) if i % 2 == 0
			else Color(0.1, 0.1, 0.1))


func _draw_rabbit(p: Vector2, s: float, asleep: bool) -> void:
	var body := Color(0.93, 0.94, 0.9)
	var line := Color(0.1, 0.12, 0.14)
	draw_circle(p, 26 * s, body)
	draw_circle(p + Vector2(0, -34 * s), 22 * s, body)
	draw_line(p + Vector2(-13, -50) * s, p + Vector2(-18, -92) * s, body, 10 * s)
	draw_line(p + Vector2(8, -50) * s, p + Vector2(12, -90) * s, body, 10 * s)
	draw_circle(p + Vector2(-18, -92) * s, 5 * s, body)
	draw_circle(p + Vector2(12, -90) * s, 5 * s, body)
	draw_circle(p + Vector2(9, -38) * s, 3.5 * s, line)
	if asleep:
		draw_line(p + Vector2(2, -38) * s, p + Vector2(16, -38) * s, line, 2 * s)
	else:
		draw_circle(p + Vector2(12, -40) * s, 5 * s, Color(1, 1, 1))
		draw_circle(p + Vector2(13, -40) * s, 2.5 * s, line)


func _draw_turtle(p: Vector2, s: float) -> void:
	var shell := Color(0.2, 0.45, 0.2)
	var skin := Color(0.55, 0.78, 0.32)
	draw_circle(p, 34 * s, shell)
	draw_circle(p + Vector2(-30, 12) * s, 12 * s, skin)
	draw_circle(p + Vector2(30, 12) * s, 12 * s, skin)
	draw_circle(p + Vector2(36, -22) * s, 17 * s, skin)
	draw_circle(p + Vector2(43, -25) * s, 3 * s, Color(0.08, 0.1, 0.1))
	draw_arc(p, 22 * s, 0, TAU, 24, Color(0.65, 0.85, 0.4), 3 * s)
	for i in 4:
		var a := i * PI * 0.5 + 0.3
		draw_line(p, p + Vector2(cos(a), sin(a)) * 24 * s,
			Color(0.1, 0.25, 0.12), 3 * s)


func _draw_cousin(p: Vector2, s: float) -> void:
	var skin := Color(0.95, 0.72, 0.52)
	var shirt := Color(1.0, 0.38, 0.3)
	var line := Color(0.12, 0.08, 0.06)
	draw_circle(p + Vector2(0, 40) * s, 58 * s, shirt)
	draw_rect(Rect2(p + Vector2(-42, 48) * s, Vector2(84, 70) * s), shirt)
	draw_circle(p + Vector2(0, -30) * s, 38 * s, skin)
	draw_arc(p + Vector2(0, -36) * s, 26 * s, PI, TAU, 16, line, 4 * s)
	draw_line(p + Vector2(-28, -30) * s, p + Vector2(-8, -30) * s, line, 5 * s)
	draw_line(p + Vector2(8, -30) * s, p + Vector2(28, -30) * s, line, 5 * s)
	# 肌肉手臂
	draw_line(p + Vector2(-48, 20) * s, p + Vector2(-78, -18) * s, skin, 24 * s)
	draw_line(p + Vector2(48, 20) * s, p + Vector2(78, -18) * s, skin, 24 * s)
	draw_circle(p + Vector2(-80, -20) * s, 14 * s, skin)
	draw_circle(p + Vector2(80, -20) * s, 14 * s, skin)
	# 口哨
	draw_line(p + Vector2(0, -6) * s, p + Vector2(0, 14) * s, line, 3 * s)
	draw_circle(p + Vector2(0, 16) * s, 6 * s, Color(0.85, 0.85, 0.8))


func _draw_cake(p: Vector2, s: float) -> void:
	draw_rect(Rect2(p + Vector2(-55, -10) * s, Vector2(110, 60) * s),
		Color(0.95, 0.78, 0.45))
	draw_rect(Rect2(p + Vector2(-55, -10) * s, Vector2(110, 18) * s),
		Color(0.98, 0.92, 0.72))
	draw_rect(Rect2(p + Vector2(-55, -10) * s, Vector2(110, 60) * s),
		Color(0.35, 0.2, 0.1), false, 3 * s)
	for i in 3:
		var x := p.x - 30 + i * 30
		draw_line(Vector2(x, p.y - 14), Vector2(x, p.y - 42), Color(0.4, 0.3, 0.2), 3)
		draw_circle(Vector2(x, p.y - 46), 5, Color(1.0, 0.9, 0.35))


func _draw_arcs(a: Vector2, b: Vector2, n: int) -> void:
	var k := 0.65 + 0.35 * absf(sin(Time.get_ticks_msec() * 0.012))
	for i in n:
		var pts := PackedVector2Array()
		for j in 9:
			var f := float(j) / 8.0
			var base := a.lerp(b, f)
			var jitter := sin(f * 37.0 + i * 4.0 + Time.get_ticks_msec() * 0.02) * 12.0
			pts.append(base + Vector2(0, jitter))
		draw_polyline(pts, Color(0.55, 0.95, 1.0, 0.55 * k), 3.0)


func _capture() -> void:
	var dir := ProjectSettings.globalize_path("res://docs/reports/longrun/feel11")
	DirAccess.make_dir_recursive_absolute(dir)
	for i in PANELS:
		_set_panel(i)
		for f in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(
			dir.path_join("opening-%d.png" % (i + 1)))
	print("CAPTURE opening comic %d panels" % PANELS)
	get_tree().quit(0)


## 取证：从第 1 格切到第 2 格，连续拍 14 帧，证明有压黑过渡。
func _capture_transition() -> void:
	var dir := ProjectSettings.globalize_path("res://screenshots/art_v2/comic_trans")
	DirAccess.make_dir_recursive_absolute(dir)
	_set_panel(0)
	await get_tree().create_timer(0.35).timeout
	_advance()
	for i in 14:
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(
			dir.path_join("trans_%02d.png" % i))
		await get_tree().create_timer(0.04).timeout
	print("CAPTURE comic transition ", dir)
	get_tree().quit(0)
