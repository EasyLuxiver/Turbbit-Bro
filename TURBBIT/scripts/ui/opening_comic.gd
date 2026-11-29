extends Control
## 开场连环画：三格 16:9 原画 + 下方独立对白区（头像/纸面/台词）。
## 原画上不叠任何对白 UI；任意键/鼠标下一格，K 跳过全部；自动 7 s 一格。
## 首次流程：漫画 → 黑场魔法爆裂 → 开场动画 → 教学；之后启动走菜单。

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const CutoutRigScene = preload("res://scenes/cutout_rig.tscn")
const RaceScript = preload("res://scripts/race.gd")
const BroPortraitScript = preload("res://scripts/ui/bro_portrait.gd")
## 制作人 2026-11-24：改成手动翻页，任意键下一张，不再自动播放。
const PANEL_TIME := 9999.0
const PANELS := 3
## 三格都是旁白；句子按换行拆开，逐句 + 逐字出现。
const TYPE_CPS := 24.0
const LINE_GAP := 0.45
## 2026-11-26：对白框高度固定，不随逐行出字拉长。
## 之前第三句出现时行数变多，PanelContainer 的最小高度被内容顶大，框整体长高。
## 这里把行数上限钉死，框永远保持 _layout 给定的高度。
const DIALOG_MAX_LINES := 5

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
var _footer_panel: PanelContainer
var _footer_label: Label
var _footer_page: Label
var _enter_ms := 0
var _race_warm_done := false
var _island_tex: Texture2D
var _magician_tex: Texture2D
var _comic_stage_tex: Texture2D
var _comic_beach_tex: Texture2D
var _comic_third_tex: Texture2D
## 2026-11-21：格子之间加 0.42 s 的压黑过渡；最后淡出再进主菜单。
const TRANS_TIME := 0.55
## 最后压黑后停一下：魔法爆裂 + 药水砸中的暗示，再进主菜单。
const FINISH_HOLD := 1.05
var _trans_t := 1.0
var _pending := -1
var _finishing := false
var _finish_hold := 0.0
var _magic_burst_played := false
## 三格共用一套正式拆件角色；不再用程序白团/绿圆代表主角。
var _comic_rig: Node2D
## 打字机 / 第三格放大抖动行
var _sentences: Array = []
var _type_t := 0.0
var _hit_line: Control
var _hit_progress := 0.0
var _hit_delay := 0.0
var _body_font: Font
var _intro_fade := 0.55
## 本页文字全部显示完的时刻（ms）；至少停 0.3 s 才允许翻页。
var _shown_at := 0
var _intro_fade_rect: ColorRect
## 制作人 2026-11-26：声音先行——先黑屏只听欢呼，再像拉帘一样从中间
## 向两侧揭开第一张，然后才逐行出字。
const LEAD_BLACK := 1.40
const CURTAIN_TIME := 0.55
## 欢呼最多放到这里（秒）就淡出收掉：4.6 + 0.9 ≈ 5.5 s，正好在拉帘之后。
const CHEER_CUT := 4.6
var _lead_t := 0.0
var _curtain_p := 0.0
var _curtain_l: ColorRect
var _curtain_r: ColorRect
var _music_started := false


var _cheer: AudioStreamPlayer


func _play_cheer() -> void:
	# 2026-11-26：声音先行——黑场里先把欢呼从很小声推上来，再出连环画。
	var st := load("res://assets/audio/intro_cheer.mp3") as AudioStream
	if st == null:
		return
	_cheer = AudioStreamPlayer.new()
	_cheer.stream = st
	# 2026-11-26：黑场里要马上听得见——-26 起步，1.6 s 推到 -15。
	# 制作人反馈：这条欢呼放满 12 s 太长，砍成 5.5 s 的一声“开场”，
	# 正好盖住黑屏 + 拉帘 + 第一页出完字。
	_cheer.volume_db = -26.0
	add_child(_cheer)
	_cheer.play()
	var tw := create_tween()
	tw.tween_property(_cheer, "volume_db", -15.0, 1.6)
	var dur := st.get_length()
	var cut_at := minf(maxf(dur - 1.0, 3.0), CHEER_CUT)
	var tw2 := create_tween()
	tw2.tween_interval(cut_at)
	tw2.tween_property(_cheer, "volume_db", -42.0, 0.9)
	tw2.tween_callback(_stop_cheer)


func _stop_cheer() -> void:
	if _cheer != null and is_instance_valid(_cheer):
		_cheer.stop()


func _ready() -> void:
	# 第二次启动：主线已看完，直接进主菜单；中途退出则按已保存的进度续播。
	# 取证/强制预览参数不受存档影响。
	print("COMIC ready")
	_enter_ms = Time.get_ticks_msec()
	# 2026-11-26：取图参数不应该被开场漫画挡住。以前必须手动指定菜单场景，
	# 忘了就会看不出图还找不到原因；这里直接跳菜单，由菜单自己截图退出。
	for flag in ["--capture-menu", "--capture-settings", "--capture-credits"]:
		if flag in OS.get_cmdline_user_args():
			get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn")
			return
	# 启动即漫画：标记本次开场流程已经走过，开场动画结束后不再回到漫画。
	GameManager.opening_flow_done = true
	# 2026-11-26：黑场里先只有欢呼，漫画 BGM 等拉开帘子再进——
	# 黑屏是用来让玩家把注意力交出来的，不能被 BGM 提前稀释。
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
	# 2026-11-29（制作人）：页脚单独一层，画在所有子控件之上，
	# 否则会被对白面板盖住（父节点的 _draw 在子节点之前）。
	_footer_panel = PanelContainer.new()
	_footer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 2026-11-29（制作人）：不要黑底，直接和对白框同一套字色显示。
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0, 0, 0, 0)
	fsb.content_margin_left = 10
	fsb.content_margin_right = 10
	fsb.content_margin_top = 2
	fsb.content_margin_bottom = 2
	_footer_panel.add_theme_stylebox_override("panel", fsb)
	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 18)
	_footer_panel.add_child(frow)
	_footer_label = Label.new()
	_footer_label.add_theme_color_override("font_color", Color(0.30, 0.20, 0.10))
	_footer_label.add_theme_font_size_override("font_size", 18)
	frow.add_child(_footer_label)
	_footer_page = Label.new()
	_footer_page.add_theme_color_override("font_color", Color(0.42, 0.32, 0.20))
	_footer_page.add_theme_font_size_override("font_size", 18)
	frow.add_child(_footer_page)
	if Locale.heading_font != null:
		_footer_label.add_theme_font_override("font", Locale.heading_font)
		_footer_page.add_theme_font_override("font", Locale.heading_font)
	_footer_panel.visible = false
	_root.add_child(_footer_panel)
	_layout()
	_play_cheer()
	_set_panel(0)
	if "--capture" in OS.get_cmdline_user_args():
		_capture_mode = true
		_lead_t = LEAD_BLACK
		_curtain_p = 1.0
		_hide_curtain()
		_capture.call_deferred()
	elif "--capture-transition" in OS.get_cmdline_user_args():
		_capture_transition.call_deferred()


func _process(delta: float) -> void:
	if _capture_mode:
		return
	# 漫画播放期间只预热贴图（逐帧 load，单线程安全）。
	# 不再在这里预装 intro/race 场景：桌面端是后台线程加载，和转场时的
	# 场景加载撞在一起会导致黑屏/崩溃。
	if not _race_warm_done:
		_race_warm_done = RaceScript.warm_textures_step(1)
	_update_curtain(delta)
	if _intro_fade > 0.0:
		_intro_fade = maxf(_intro_fade - delta, 0.0)
		if _intro_fade_rect != null and is_instance_valid(_intro_fade_rect):
			_intro_fade_rect.color.a = clampf(_intro_fade / 0.55, 0.0, 1.0)
			_intro_fade_rect.visible = _intro_fade > 0.0
	# 2026-11-29（制作人）：页脚必须和对白框一起出现——不能提前单独显示。
	# 只有“这一页的文字打完、没有在过渡/压黑”时才显示。
	if _footer_panel != null:
		var dialog_ready: bool = _trans_t >= 1.0 and _curtain_p >= 1.0 			and not _finishing and not _done and _type_done()
		_footer_panel.visible = dialog_ready
	if not _finishing and _trans_t >= 1.0 and _curtain_p >= 1.0:
		_type_t += delta
		_update_typewriter()
		if _type_done():
			if _shown_at == 0:
				_shown_at = Time.get_ticks_msec()
		else:
			_shown_at = 0
		if _panel == 2:
			_update_hit_line(delta)
	# 压黑完成后保持几拍：等爆裂声和“被药水砸中”的余韵过去，再进主菜单。
	if _finishing and _trans_t >= 1.0:
		_root.modulate = Color(1, 1, 1, 0.0)
		_finish_hold += delta
		queue_redraw()
		if _finish_hold >= FINISH_HOLD:
			# 固定链路：漫画 → 开场动画。
			GameManager.story_seen = true
			GameManager.save_story()
			get_tree().change_scene_to_file("res://scenes/intro.tscn")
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
			# 2026-11-28：音效包里已经有正式的“药水摔碎”，接上了。
			AudioManager.play("glass_break", -3.0)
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
	# 刚进漫画的 0.5s 忽略输入：防止菜单点 START 的那一下把第一格翻掉。
	if Time.get_ticks_msec() - _enter_ms < 500:
		return
	# 拉帘没走完之前不接受翻页：第一页必须完整被“拉开”。
	if _curtain_p < 1.0:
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
	elif _page_ready():
		_advance()
	else:
		_reveal_current_sentence()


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
	# 对话框也立刻隐藏：不再跟着淡出/重排，黑场里什么都不画。
	if _root != null and is_instance_valid(_root):
		_root.visible = false
	_hide_curtain()
	_stop_cheer()
	_finishing = true
	# 制作人 2026-11-24：占位音效听着怪，先去掉；等正式“药水摔碎”再挂。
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
	outer.add_theme_constant_override("separation", 2)
	_dialog.add_child(outer)
	for i in DIALOG_MAX_LINES:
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
	# 制作人 2026-11-24：对话框出现时一起出现——
	# 左下：K 跳过全部 / 任意键下一格；右下：页码。
	_skip = UiTheme.make_label("", 18, Color(0.30, 0.20, 0.10))
	_skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_skip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(_skip)
	_index = UiTheme.make_label("", 16, Color(0.30, 0.20, 0.10))
	_index.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_index.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(_index)
	# 完整 Noto 子集，避免 Web/桌面缺字。
	# 2026-11-28：统一用完整版荆南（全游戏一套字形）。
	var body_font: Font = Locale.heading_font
	if body_font == null:
		body_font = load("res://assets/fonts/KeinannPOP-Turbbit.ttf") as Font
	if body_font != null:
		for row in _dialog_rows:
			row["label"].add_theme_font_override("font", body_font)
		_skip.add_theme_font_override("font", body_font)
		_index.add_theme_font_override("font", body_font)
	_body_font = body_font
	# 第三格的放大抖动行：加在对话框之后，保证画在纸面之上。
	_hit_line = preload("res://scripts/ui/comic_hit_line.gd").new()
	_hit_line.visible = false
	_root.add_child(_hit_line)
	# 开场黑场淡入。
	_intro_fade_rect = ColorRect.new()
	_intro_fade_rect.color = Color(0, 0, 0, 1)
	_intro_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_intro_fade_rect)
	# 拉帘用的两块黑幕，最后加，保证盖在所有元素之上。
	_curtain_l = _make_curtain()
	_curtain_r = _make_curtain()
	_root.add_child(_curtain_l)
	_root.add_child(_curtain_r)
	_shell_tex = load("res://art_source/ui/avatars_1124/avatar_turtle.png") as Texture2D
	for row in _dialog_rows:
		row["shell"].texture = _shell_tex


func _make_curtain() -> ColorRect:
	var rect := ColorRect.new()
	rect.color = Color(0, 0, 0, 1)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.visible = false
	return rect


func _hide_curtain() -> void:
	if _curtain_l != null and is_instance_valid(_curtain_l):
		_curtain_l.visible = false
	if _curtain_r != null and is_instance_valid(_curtain_r):
		_curtain_r.visible = false


## 黑场 + 拉帘：先全黑，再从画面中线向两侧打开。
func _update_curtain(delta: float) -> void:
	if _lead_t < LEAD_BLACK:
		_lead_t = minf(LEAD_BLACK, _lead_t + delta)
	elif _curtain_p < 1.0:
		_curtain_p = minf(1.0, _curtain_p + delta / CURTAIN_TIME)
	if _curtain_p >= 1.0 and not _music_started:
		_music_started = true
		MusicManager.play("comic")
	var vp := size if size.x > 1.0 else get_viewport_rect().size
	var p := _curtain_p * _curtain_p * (3.0 - 2.0 * _curtain_p)
	if _lead_t < LEAD_BLACK:
		p = 0.0
	var half := vp.x * 0.5 * p
	var w := maxf(vp.x * 0.5 - half, 0.0)
	if _curtain_l != null and is_instance_valid(_curtain_l):
		_curtain_l.visible = _curtain_p < 1.0
		_curtain_l.position = Vector2.ZERO
		_curtain_l.size = Vector2(w, vp.y)
	if _curtain_r != null and is_instance_valid(_curtain_r):
		_curtain_r.visible = _curtain_p < 1.0
		_curtain_r.position = Vector2(vp.x - w, 0.0)
		_curtain_r.size = Vector2(w, vp.y)


func _make_dialog_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	# 2026-11-26（制作人）：第一格和第二格的台词行距不一样——根因是一整段
	# 塞进同一个 Label 里，撞到回退字体（“——”）的那一行会被撑高。
	# 现在一句一行、每行固定高度，行距就永远一致。
	row.custom_minimum_size = Vector2(0, 38)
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
	# 行数封顶：内容再多也不许把这个框撑高。
	label.max_lines_visible = DIALOG_MAX_LINES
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
	# 2026-11-26：上下内边距收紧 4 px，最长的第二页也塞得进固定高度，框不会再长高。
	flat.content_margin_top = 8
	flat.content_margin_bottom = 6
	return flat


func _place_footer(dlg: Rect2) -> void:
	if _footer_panel == null:
		return
	_footer_panel.reset_size()
	var fs := _footer_panel.get_combined_minimum_size()
	_footer_panel.position = Vector2(
		dlg.position.x + dlg.size.x - fs.x - 22.0,
		dlg.position.y + dlg.size.y - fs.y - 8.0)


func _layout() -> void:
	var vp := size if size.x > 1.0 else get_viewport_rect().size
	var panel := _panel_rect(vp)
	var dlg := _dialog_rect(vp)
	_dialog.position = dlg.position
	_dialog.size = dlg.size
	var avatar := 56.0 if vp.y >= 800.0 else 46.0
	var font_size := 23 if vp.y >= 800.0 else 19
	# 2026-11-29（制作人）：页脚放右下角，字号和对白统一。
	if _footer_panel != null:
		if _footer_label != null:
			_footer_label.add_theme_font_size_override("font_size", font_size)
		if _footer_page != null:
			_footer_page.add_theme_font_size_override("font_size", font_size)
		_place_footer(dlg)
	for row in _dialog_rows:
		row["holder"].custom_minimum_size = Vector2(avatar, avatar)
		row["rabbit"].custom_minimum_size = Vector2(avatar, avatar)
		row["turtle"].custom_minimum_size = Vector2(avatar, avatar)
		row["shell"].custom_minimum_size = Vector2(avatar, avatar)
		row["label"].add_theme_font_size_override("font_size", font_size)
	if _hit_line != null:
		# 制作人 2026-11-24：放大行放正中间，不再贴着页脚。
		_hit_line.size = Vector2(dlg.size.x - 48.0, 108.0)
		_hit_line.position = Vector2(dlg.position.x + 24.0,
			dlg.position.y + (dlg.size.y - _hit_line.size.y) * 0.5)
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
	# 2026-11-26：高度按“最长的第二页（5 行）”一次给足，框不随出字长高。
	return Rect2(panel.position.x, top, panel.size.x, vp.y - 6.0 - top)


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
	_type_t = 0.0
	_shown_at = 0
	_hit_progress = 0.0
	_hit_delay = 0.0
	_sentences.clear()
	var text := ""
	if i == 0:
		text = Locale.t("comic.1.narr") + "
" + Locale.t("comic.1.b")
	elif i == 1:
		text = Locale.t("comic.2.narr")
	else:
		text = Locale.t("comic.3.narr")
	for part in text.split("
", false):
		if String(part).strip_edges() != "":
			_sentences.append(String(part))
	_set_dialog(_sentences, [])
	for row in _dialog_rows:
		row["label"].text = ""
	if _hit_line != null:
		_hit_line.visible = false
		_hit_progress = 0.0
	_skip.text = Locale.t("comic.skip_next")
	_index.text = "%d / %d" % [i + 1, PANELS]
	if _footer_label != null:
		_footer_label.text = Locale.t("comic.skip_next")
		_footer_page.text = "%d / %d" % [i + 1, PANELS]
		var vp2 := size if size.x > 1.0 else get_viewport_rect().size
		_place_footer(_dialog_rect(vp2))
	# 2026-11-29（制作人）：页脚原来放在对白框内部，行数一多就被挤出去、
	# 看不见。改成画在画面最底部（见 _draw_footer_hint），一定可见。
	_skip.visible = false
	_index.visible = false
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


## 全部句子已经显示完？
func _type_done() -> bool:
	var total := 0
	for sent in _sentences:
		total += String(sent).length()
	return _visible_chars() >= total


## 点击一下：把“当前正在打的那句”直接补全（不影响后面的句子）。
## 本页是否“已经完整显示并停留够久”：文字全部出现、第三格的放大行播完、
## 并且从全部出现那一刻起至少过了 0.3 s，才允许翻页/黑屏。
func _page_ready() -> bool:
	if not _type_done():
		return false
	if _panel == 2 and _hit_line != null and _hit_progress < 0.99:
		return false
	if _shown_at == 0:
		return false
	return Time.get_ticks_msec() - _shown_at >= 300


func _reveal_current_sentence() -> void:
	var t := _type_t
	var acc := 0.0
	for sent in _sentences:
		var n := String(sent).length()
		var reveal := float(n) / TYPE_CPS
		if t < reveal:
			_type_t = acc + reveal
			_update_typewriter()
			return
		acc += reveal + LINE_GAP
		t -= reveal + LINE_GAP
	if _panel == 2 and _hit_line != null:
		_hit_progress = 1.0
		_hit_line.progress = 1.0
		_hit_line.queue_redraw()


func _update_typewriter() -> void:
	if _sentences.is_empty() or _dialog_rows.is_empty():
		return
	var shown := _visible_chars()
	for i in _dialog_rows.size():
		var lab: Label = _dialog_rows[i]["label"]
		if i >= _sentences.size():
			lab.text = ""
			continue
		var sent := String(_sentences[i])
		var take := clampi(shown, 0, sent.length())
		lab.text = sent.substr(0, take)
		shown -= take


func _visible_chars() -> int:
	var t := _type_t
	var shown := 0
	for sent in _sentences:
		var n := String(sent).length()
		var reveal := float(n) / TYPE_CPS
		if t < reveal:
			return shown + int(maxf(t, 0.0) * TYPE_CPS)
		shown += n
		t -= reveal
		if t < LINE_GAP:
			return shown
		t -= LINE_GAP
	return shown


## 第三格：“有个东西掉下来了？！”逐字出现，字号越来越大，轻微抖动。
func _update_hit_line(delta: float) -> void:
	if _hit_line == null or _sentences.is_empty():
		return
	var first := String(_sentences[0])
	var done_at := float(first.length()) / TYPE_CPS
	if _type_t < done_at:
		return
	_hit_delay += delta
	if _hit_delay < 0.45:
		return
	if not _hit_line.visible:
		_hit_line.visible = true
		_hit_line.text = Locale.t("comic.3.hit")
		_hit_line.font = _body_font
	_hit_progress = clampf((_hit_delay - 0.45) / 0.9, 0.0, 1.0)
	_hit_line.progress = _hit_progress
	_hit_line.queue_redraw()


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
	# 最后一格按下去就立刻全黑，不再边淡出边重画第三格。
	if _finishing:
		return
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


func _draw_sky(panel: Rect2) -> void:
	draw_rect(panel, Color(0.32, 0.56, 0.68))
	draw_rect(Rect2(panel.position.x, panel.position.y + panel.size.y * 0.62,
		panel.size.x, panel.size.y * 0.38), Color(0.06, 0.28, 0.36))
	draw_line(Vector2(panel.position.x, panel.position.y + panel.size.y * 0.62),
		Vector2(panel.end.x, panel.position.y + panel.size.y * 0.62),
		Color(0.75, 0.95, 1.0, 0.7), 3.0)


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


func _capture() -> void:
	var dir := ProjectSettings.globalize_path("res://docs/reports/longrun/feel11")
	DirAccess.make_dir_recursive_absolute(dir)
	for i in PANELS:
		_set_panel(i)
		# 取证模式不走 _process：手动把文字和放大行补到终态，并关掉开场淡入。
		if _intro_fade_rect != null:
			_intro_fade_rect.visible = false
		if not _dialog_rows.is_empty():
			_dialog_rows[0]["label"].text = "
".join(_sentences)
		if i == 2 and _hit_line != null:
			_hit_line.visible = true
			_hit_line.text = Locale.t("comic.3.hit")
			_hit_line.font = _body_font
			_hit_line.progress = 1.0
			_hit_line.queue_redraw()
		# 等打字机/第三格放大行播完再拍。
		# 取证模式不走 _process：这里手动把页脚补成“文字已打完”的状态。
		if _footer_panel != null:
			_footer_panel.visible = true
		await get_tree().create_timer(2.6 if i < 2 else 3.6).timeout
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


## 2026-11-29（制作人）：底部页脚——K 跳过全部 · 任意键继续 + 页码。
## 直接画在屏幕上，不放进对白框，避免被行数挤出去。
func _draw_footer_hint(vp: Vector2) -> void:
	var font: Font = Locale.heading_font
	if font == null:
		font = ThemeDB.fallback_font
	var text := Locale.t("comic.skip_next")
	var page := "%d / %d" % [_panel + 1, PANELS]
	var fs := 18 if vp.y >= 800.0 else 15
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pw := font.get_string_size(page, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bar_w := tw + pw + 64.0
	var bx := (vp.x - bar_w) * 0.5
	var by := vp.y - 40.0
	# 深墨底 + 奶油字：对白框本身就是奶油色，浅底会糊在一起看不见。
	draw_rect(Rect2(bx, by, bar_w, fs + 16.0), Color(0.18, 0.13, 0.08, 0.88))
	draw_rect(Rect2(bx, by, bar_w, fs + 16.0), Color(1.0, 0.94, 0.78, 0.55), false, 1.5)
	draw_string(font, Vector2(bx + 16.0, by + fs + 5.0), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.94, 0.78))
	draw_string(font, Vector2(bx + bar_w - pw - 16.0, by + fs + 5.0), page,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.86, 0.55))


