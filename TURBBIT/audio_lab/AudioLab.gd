extends Control
## TURBBIT Audio Lab
## 单独的试听/核对工具：不玩关卡、不需要无敌，直接播所有 SFX，
## 也可以加载音乐文件，在音乐上叠音效试听。

const SFX := [
	{"id": "rabbit_jump_01", "dur": "0.43 s", "desc": "兔子起跳 / 蹬踏 / 开场跳上壳"},
	{"id": "rabbit_jump_02", "dur": "0.39 s", "desc": "备用跳跃（当前代码未触发）"},
	{"id": "rabbit_land", "dur": "0.59 s", "desc": "兔子落回壳上"},
	{"id": "turtle_leap", "dur": "0.82 s", "desc": "乌龟跃起（↑）"},
	{"id": "turtle_dive", "dur": "0.74 s", "desc": "乌龟开始下潜（↓）"},
	{"id": "turtle_surface", "dur": "0.78 s", "desc": "乌龟浮回水面"},
	{"id": "splash_big_01", "dur": "0.72 s", "desc": "备用大水花（当前未触发）"},
	{"id": "splash_big_02", "dur": "1.28 s", "desc": "兔子真正落水"},
	{"id": "catch", "dur": "0.39 s", "desc": "乌龟接住兔子 / 救援成功"},
	{"id": "hit_soft_01", "dur": "0.48 s", "desc": "轻撞 / 教程危险提示"},
	{"id": "hit_soft_02", "dur": "0.50 s", "desc": "轻撞（第二种）"},
	{"id": "hit_hard", "dur": "0.94 s", "desc": "重撞 / 失败"},
	{"id": "shark_tell", "dur": "1.90 s", "desc": "鲨鱼预警（出手前）"},
	{"id": "shark_bite", "dur": "0.99 s", "desc": "鲨鱼咬中"},
	{"id": "oxygen_low", "dur": "0.44 s", "desc": "氧气进入低/危险档"},
	{"id": "shift", "dur": "0.31 s", "desc": "切人音效（当前代码未触发，留给后续）"},
	{"id": "finish", "dur": "1.42 s", "desc": "冲过终点"},
	{"id": "ui_confirm", "dur": "0.49 s", "desc": "菜单/暂停/结算按钮"},
]

var _streams := {}
var _sfx_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _status: Label
var _music_label: Label
var _sfx_slider: HSlider
var _music_slider: HSlider
var _tour_token := 0
var _file_dialog: FileDialog
var _sfx_rows: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ensure_music_bus()
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = "Master"
	_sfx_player.volume_db = -4.0
	add_child(_sfx_player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	_music_player.volume_db = -8.0
	add_child(_music_player)
	_build()
	_status.text = "选一个音效，或点 AUTO TOUR 顺序试听。"
	_music_slider.value_changed.connect(_on_music_volume)
	_sfx_slider.value_changed.connect(_on_sfx_volume)
	_on_sfx_volume(_sfx_slider.value)
	_on_music_volume(_music_slider.value)
	if "--audio-selftest" in OS.get_cmdline_user_args():
		_selftest.call_deferred()


func _ensure_music_bus() -> void:
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == "Music":
			return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, "Music")
	AudioServer.set_bus_send(idx, "Master")


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.055, 0.075)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var title := _label("TURBBIT · AUDIO LAB", 30, Color(1.0, 0.84, 0.42))
	root.add_child(title)
	var sub := _label("不玩关卡 · 不需要无敌 · 直接点播 / 自动轮播 / 加载音乐试听", 17,
		Color(0.72, 0.80, 0.88))
	root.add_child(sub)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	root.add_child(top)
	top.add_child(_button("AUTO TOUR 全试听", _auto_tour))
	top.add_child(_button("DEMO 常用组合", _demo_sequence))
	top.add_child(_button("STOP 全部停止", _stop_all))
	top.add_child(_spacer())
	top.add_child(_label("SFX", 16, Color(0.8, 0.86, 0.92)))
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.01
	_sfx_slider.value = 0.85
	_sfx_slider.custom_minimum_size = Vector2(150, 0)
	top.add_child(_sfx_slider)

	var music_row := HBoxContainer.new()
	music_row.add_theme_constant_override("separation", 12)
	root.add_child(music_row)
	music_row.add_child(_button("LOAD MUSIC 加载音乐…", _open_music))
	music_row.add_child(_button("音乐 播放/暂停", _toggle_music))
	music_row.add_child(_label("MUSIC", 16, Color(0.8, 0.86, 0.92)))
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.01
	_music_slider.value = 0.65
	_music_slider.custom_minimum_size = Vector2(150, 0)
	music_row.add_child(_music_slider)
	_music_label = _label("未加载音乐", 16, Color(0.7, 0.78, 0.86))
	music_row.add_child(_music_label)

	var line := HSeparator.new()
	root.add_child(line)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	_sfx_rows = VBoxContainer.new()
	_sfx_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_rows.add_theme_constant_override("separation", 6)
	scroll.add_child(_sfx_rows)
	_build_rows()

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	root.add_child(bottom)
	_status = _label("", 18, Color(0.62, 0.95, 1.0))
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(_status)
	bottom.add_child(_label("音量条：左=SFX / 右=Music；音乐默认循环。", 14,
		Color(0.55, 0.62, 0.7)))

	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.filters = PackedStringArray(["*.ogg, *.wav, *.mp3 ; 音乐文件"])
	_file_dialog.title = "选择音乐文件（ogg / wav / mp3）"
	_file_dialog.size = Vector2i(900, 620)
	_file_dialog.file_selected.connect(_load_music)
	add_child(_file_dialog)


func _build_rows() -> void:
	for item in SFX:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.custom_minimum_size = Vector2(0, 36)
		var id := _label(String(item["id"]), 18, Color(0.97, 0.94, 0.86))
		id.custom_minimum_size = Vector2(190, 0)
		row.add_child(id)
		var dur := _label(String(item["dur"]), 16, Color(0.62, 0.72, 0.82))
		dur.custom_minimum_size = Vector2(64, 0)
		row.add_child(dur)
		var desc := _label(String(item["desc"]), 16, Color(0.78, 0.82, 0.86))
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(desc)
		var b := _button("PLAY", func() -> void: _play(String(item["id"])))
		b.custom_minimum_size = Vector2(80, 32)
		row.add_child(b)
		_sfx_rows.add_child(row)


func _play(id: String) -> void:
	var s: AudioStream = _streams.get(id)
	if s == null:
		# 源码工程 / macOS：直接读 WAV，不依赖 Godot 导入缓存。
		s = AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(
			"res://audio/%s.wav" % id))
		_streams[id] = s
	if s == null:
		_status.text = "找不到音效：" + id
		return
	_sfx_player.stream = s
	_sfx_player.play()
	_status.text = "▶ " + id


func _auto_tour() -> void:
	_tour_token += 1
	var token := _tour_token
	_stop_all_silent()
	for item in SFX:
		if token != _tour_token:
			return
		_play(String(item["id"]))
		await get_tree().create_timer(1.05).timeout
	if token == _tour_token:
		_status.text = "AUTO TOUR 结束"


func _demo_sequence() -> void:
	_tour_token += 1
	var token := _tour_token
	_stop_all_silent()
	var seq := [
		["shift", "切人（预留音效）"], ["rabbit_jump_01", "兔子起跳"],
		["turtle_leap", "乌龟跃起"], ["rabbit_land", "兔子落壳"],
		["turtle_dive", "乌龟下潜"], ["splash_big_02", "落水"],
		["shark_tell", "鲨鱼预警"], ["shark_bite", "鲨鱼咬中"],
		["catch", "接住"], ["hit_soft_01", "轻撞"], ["finish", "终点"],
	]
	for pair in seq:
		if token != _tour_token:
			return
		_play(String(pair[0]))
		_status.text = "DEMO ▶ %s — %s" % [String(pair[0]), String(pair[1])]
		await get_tree().create_timer(1.15).timeout


func _stop_all() -> void:
	_tour_token += 1
	_stop_all_silent()
	_status.text = "已停止"


func _stop_all_silent() -> void:
	_sfx_player.stop()
	_music_player.stop()


func _open_music() -> void:
	_file_dialog.popup_centered()


func _load_music(path: String) -> void:
	var ext := path.get_extension().to_lower()
	var stream: AudioStream = null
	if ext == "ogg":
		stream = AudioStreamOggVorbis.load_from_file(path)
		if stream != null:
			stream.loop = true
	elif ext == "wav":
		stream = AudioStreamWAV.load_from_file(path)
		if stream != null:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	elif ext == "mp3":
		stream = AudioStreamMP3.load_from_file(path)
		if stream != null:
			stream.loop = true
	if stream == null:
		_music_label.text = "加载失败：" + path.get_file()
		return
	_music_player.stream = stream
	_music_player.play()
	_music_label.text = "▶ " + path.get_file()
	_status.text = "音乐已加载并循环：" + path.get_file()


func _toggle_music() -> void:
	if _music_player.stream == null:
		_status.text = "先 LOAD MUSIC 选一个音乐文件"
		return
	if _music_player.playing:
		_music_player.stop()
		_music_label.text = "Ⅱ " + _music_label.text.trim_prefix("▶ ").trim_prefix("Ⅱ ")
		_status.text = "音乐暂停"
	else:
		_music_player.play()
		_music_label.text = "▶ " + _music_label.text.trim_prefix("▶ ").trim_prefix("Ⅱ ")
		_status.text = "音乐播放（循环）"


func _on_sfx_volume(v: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))


func _on_music_volume(v: float) -> void:
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == "Music":
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))
			return


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 17)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.21, 0.27)
	sb.border_color = Color(0.58, 0.68, 0.76)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
		b.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.84, 0.42))
	b.pressed.connect(cb)
	return b


func _spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


func _selftest() -> void:
	var ok := 0
	var missing: Array[String] = []
	for item in SFX:
		var id := String(item["id"])
		var st: AudioStream = AudioStreamWAV.load_from_file(
			ProjectSettings.globalize_path("res://audio/%s.wav" % id))
		if st != null:
			ok += 1
		else:
			missing.append(id)
	print("AUDIO LAB SELFTEST loaded=%d/%d missing=%s" % [ok, SFX.size(), str(missing)])
	get_tree().quit(0 if missing.is_empty() else 1)
