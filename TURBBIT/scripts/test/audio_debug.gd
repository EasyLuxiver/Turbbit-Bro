extends Node
## AUDIO-DEBUG 游戏内调试入口：
## 直接进入真实 race，保留画面/HUD/碰撞/音效；可开保护、传送、触发全部音效、加载音乐。
## 不改变正式主场景；这个场景只给音乐同学在 Godot 里运行。

const LevelData = preload("res://scripts/systems/level_data.gd")
const RaceScene = preload("res://scenes/race.tscn")

## 2026-11-28：与 assets/audio/ 现行 28 条一一对应（旧素材已退役）。
const SFX := [
	"clam_hit", "shark_hit", "log_hit", "wall_hit", "gull_hit",
	"puffer_hit", "buoy_hit",
	"rabbit_jump_01", "rabbit_land", "catch", "turtle_leap", "rabbit_crouch",
	"turtle_dive", "turtle_surface", "turtle_bonk", "stamina_exhausted",
	"oxygen_low", "hit_hard", "hit_soft_01", "hit_soft_02", "rescue_fail",
	"splash_big_02", "splash_small", "finish", "result_sting", "fail_sting",
	"shift",
	"bird_screech", "bird_dive", "glass_break", "shark_bite", "shark_tell",
	"ui_move", "ui_pause", "ui_resume",
]

## 还没有内嵌文件、需要她补的事件槽；放外部文件后按钮和游戏钩子会用到。
const EXTRA_SFX := [
	"ui_move", "ui_hover", "ui_back", "ui_pause", "ui_resume",
	"countdown", "zone_enter",
	"bird_screech", "bird_dive", "eel_zap", "net_drop", "sluice_creak",
	"rock_bump", "log_hit", "wall_hit", "octopus_slam", "puffer_puff",
	"crab_snap", "splash_small", "bubble", "oxygen_critical",
	"rescue_fail", "stamina_exhausted", "bonk", "result_sting", "fail_sting",
]
const MUSIC_SLOTS := [
	"menu", "zone1", "zone2", "zone3", "result", "fail",
	"amb_ocean", "amb_wind", "amb_dock", "amb_underwater",
]

var race: Node
var _layer: CanvasLayer
var _panel: PanelContainer
var _status: Label
var _hazards_on := false
var _music_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _music_label: Label
var _file_dialog: FileDialog
var _music_slider: HSlider
var _sfx_slider: HSlider
var _flash_buttons := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioManager.enable_debug()
	MusicManager.enable_debug()
	_ensure_music_bus()
	GameManager.test_no_best = true
	GameManager.audio_debug_god = true
	GameManager.state = GameManager.GameState.RUNNING
	race = RaceScene.instantiate()
	race.test_no_opening = true
	race.test_no_finish = true
	race.opening_active = false
	race.test_no_lessons = true
	race.test_no_coop_hint = true
	race.audio_debug_god = true
	add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	race.opening_active = false
	race.test_no_finish = true
	race.world_end = LevelData.WORLD_END
	race.test_disable_hazards = true
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.current_control = "rabbit"
	race.turtle.reset(Vector2(LevelData.RACE_START_X, race.surface_ref()))
	race.turtle.base_speed = 220.0
	race.turtle.speed = 220.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = "Master"
	_sfx_player.volume_db = -4.0
	add_child(_sfx_player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	_music_player.volume_db = -8.0
	add_child(_music_player)
	_build_ui()
	_status.text = "保护已开 · 默认无危险 · H 开/关危险"
	MusicManager.play_zone(1)
	_update_camera()
	if "--audio-debug-selftest" in OS.get_cmdline_user_args():
		print("AUDIO DEBUG READY groups=%d sfx=%d x=%.0f" % [
			race.hazard_groups.size(), SFX.size(), race.turtle.position.x])
		get_tree().quit(0)


func _ensure_music_bus() -> void:
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == "Music":
			return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, "Music")
	AudioServer.set_bus_send(idx, "Master")


func _update_camera() -> void:
	if race != null and race.camera != null:
		race.camera.position = Vector2(race.turtle.position.x, 300.0)
		race.queue_redraw()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 80
	add_child(_layer)
	_panel = PanelContainer.new()
	_panel.position = Vector2(1080, 12)
	_panel.custom_minimum_size = Vector2(500, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.07, 0.90)
	sb.border_color = Color(0.55, 0.75, 0.85, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_panel.add_theme_stylebox_override("panel", sb)
	_layer.add_child(_panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(478, 620)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	box.add_child(_label("AUDIO DEBUG · 真实游戏", 22, Color(1.0, 0.84, 0.42)))
	box.add_child(_label("鼠标点按钮 · H 开关危险 · G 重置事故 · F8 隐藏面板", 14,
		Color(0.72, 0.82, 0.9)))
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	box.add_child(nav)
	nav.add_child(_button("Z1", func() -> void: _teleport(400.0)))
	nav.add_child(_button("Z2", func() -> void: _teleport(10000.0)))
	nav.add_child(_button("Z3", func() -> void: _teleport(34000.0)))
	nav.add_child(_button("下一组", _teleport_next))
	nav.add_child(_button("重置", _reset_actors))
	var hz := HBoxContainer.new()
	hz.add_theme_constant_override("separation", 8)
	box.add_child(hz)
	hz.add_child(_button("危险 ON/OFF", _toggle_hazards))
	hz.add_child(_label("默认关：自由跑图；打开后仍不会失败", 14,
		Color(0.7, 0.78, 0.86)))
	box.add_child(_label("全部音效槽（触发时按钮闪一下）", 16, Color(0.85, 0.9, 0.95)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	for id in SFX:
		grid.add_child(_sfx_slot_button(id))
	box.add_child(_label("新增事件槽（放外部文件后生效；游戏钩子见说明）", 14,
		Color(0.78, 0.86, 0.92)))
	var grid2 := GridContainer.new()
	grid2.columns = 2
	grid2.add_theme_constant_override("h_separation", 6)
	grid2.add_theme_constant_override("v_separation", 4)
	box.add_child(grid2)
	for id in EXTRA_SFX:
		grid2.add_child(_sfx_slot_button(id))
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	box.add_child(tools)
	tools.add_child(_button("打开音频目录", _open_audio_folder))
	tools.add_child(_button("重载外部文件", _reload_external))
	tools.add_child(_button("慢速 0.5×/1×", _toggle_slow))
	box.add_child(HSeparator.new())
	box.add_child(_label("音乐槽（把文件放进 music/<槽位名>.ogg|wav|mp3）", 16,
		Color(0.85, 0.9, 0.95)))
	var mgrid := GridContainer.new()
	mgrid.columns = 2
	mgrid.add_theme_constant_override("h_separation", 6)
	mgrid.add_theme_constant_override("v_separation", 4)
	box.add_child(mgrid)
	for slot in MUSIC_SLOTS:
		mgrid.add_child(_music_slot_button(slot))
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 8)
	box.add_child(mrow)
	mrow.add_child(_button("加载临时音乐…", _open_music))
	mrow.add_child(_button("播放/暂停", _toggle_music))
	_music_label = _label("未加载", 14, Color(0.7, 0.8, 0.88))
	mrow.add_child(_music_label)
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 8)
	box.add_child(vrow)
	vrow.add_child(_label("SFX", 14, Color(0.8, 0.86, 0.92)))
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.01
	_sfx_slider.value = 0.85
	_sfx_slider.custom_minimum_size = Vector2(130, 0)
	vrow.add_child(_sfx_slider)
	vrow.add_child(_label("Music", 14, Color(0.8, 0.86, 0.92)))
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.01
	_music_slider.value = 0.65
	_music_slider.custom_minimum_size = Vector2(130, 0)
	vrow.add_child(_music_slider)
	_sfx_slider.value_changed.connect(_on_sfx_volume)
	_music_slider.value_changed.connect(_on_music_volume)
	_on_sfx_volume(_sfx_slider.value)
	_on_music_volume(_music_slider.value)
	_status = _label("", 15, Color(0.62, 0.95, 1.0))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)

	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.filters = PackedStringArray(["*.ogg, *.wav, *.mp3 ; 音乐文件"])
	_file_dialog.size = Vector2i(900, 620)
	_file_dialog.file_selected.connect(_load_music)
	_layer.add_child(_file_dialog)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_F8 or event.keycode == KEY_F8:
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_H or event.keycode == KEY_H:
		_toggle_hazards()
	elif event.physical_keycode == KEY_G or event.keycode == KEY_G:
		_reset_actors()


func _teleport(x: float) -> void:
	GameManager.accident_state = "NONE"
	GameManager.set_oxygen(GameManager.oxygen_capacity())
	race.turtle.reset(Vector2(x, race.surface_ref()))
	race.turtle.base_speed = float(race.current_zone.get("base_speed", 220.0))
	race.turtle.speed = race.turtle.base_speed
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	GameManager.current_control = "rabbit"
	GameManager.state = GameManager.GameState.RUNNING
	race.camera.position = Vector2(x, 300.0)
	race.queue_redraw()
	_status.text = "传送到 x=%.0f" % x


func _teleport_next() -> void:
	var x: float = race.turtle.position.x
	var best := 1.0e18
	for g in race.hazard_groups:
		var gx: float = LevelData.group_start(g)
		if gx > x + 80.0 and gx < best:
			best = gx
	if best > 1.0e17:
		_status.text = "前面没有障碍了"
		return
	_teleport(best - 520.0)


func _reset_actors() -> void:
	if race.has_method("audio_debug_reset"):
		race.audio_debug_reset()
		_update_camera()
		_status.text = "已重置事故/骑乘"


func _toggle_hazards() -> void:
	_hazards_on = not _hazards_on
	race.test_disable_hazards = not _hazards_on
	_status.text = "危险 %s（保护仍开）" % ("ON" if _hazards_on else "OFF")


func _sfx_slot_button(id: String) -> Button:
	var b := _button(id, func() -> void: _play(id))
	b.custom_minimum_size = Vector2(220, 30)
	b.add_theme_font_size_override("font_size", 14)
	var ext := AudioManager.external_status(id)
	if ext != "":
		b.text = id + "  [外]"
		b.tooltip_text = "外部文件：" + ext
	elif AudioManager.has_sound(id):
		b.tooltip_text = "内嵌音效；可放外部 sfx/" + id + ".wav 覆盖"
	else:
		b.text = id + "  [缺]"
		b.tooltip_text = "缺文件：把 " + id + ".wav 放进 sfx/"
	_flash_buttons[id] = b
	return b


func _music_slot_button(slot: String) -> Button:
	var b := _button(slot, func() -> void: _play_music_slot(slot))
	b.custom_minimum_size = Vector2(220, 30)
	b.add_theme_font_size_override("font_size", 14)
	var p := MusicManager.slot_status(slot)
	if p != "":
		b.text = slot + "  [外]"
		b.tooltip_text = "找到：" + p
	else:
		b.text = slot + "  [缺]"
		b.tooltip_text = "把文件放到 music/" + slot + ".ogg|wav|mp3"
	_flash_buttons["music:" + slot] = b
	return b


func _play_music_slot(slot: String) -> void:
	MusicManager.play(slot)
	_status.text = "音乐槽 ▶ " + slot
	_flash("music:" + slot)


func _open_audio_folder() -> void:
	var d: String = AudioManager.external_dir
	if d == "":
		d = MusicManager.base_dir
	if d != "":
		OS.shell_open(d)
		_status.text = "已打开：" + d


func _reload_external() -> void:
	AudioManager.reload_external()
	MusicManager.reload()
	_status.text = "已重载外部 sfx/music（改完文件不用重启）"


func _toggle_slow() -> void:
	Engine.time_scale = 0.5 if Engine.time_scale >= 1.0 else 1.0
	_status.text = "速度 %.1f×" % Engine.time_scale


func _flash(key: String) -> void:
	var b: Button = _flash_buttons.get(key)
	if b == null or not is_instance_valid(b):
		return
	b.modulate = Color(1.0, 0.82, 0.35)
	var tw := create_tween()
	tw.tween_property(b, "modulate", Color.WHITE, 0.45)


func _play(id: String) -> void:
	AudioManager.play(id, -4.0)
	_status.text = "▶ " + id
	_flash(id)


func _open_music() -> void:
	_file_dialog.popup_centered()


func _load_music(path: String) -> void:
	var ext := path.get_extension().to_lower()
	var st: AudioStream = null
	if ext == "ogg":
		st = AudioStreamOggVorbis.load_from_file(path)
		if st != null:
			st.loop = true
	elif ext == "wav":
		st = AudioStreamWAV.load_from_file(path)
		if st != null:
			st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	elif ext == "mp3":
		st = AudioStreamMP3.load_from_file(path)
		if st != null:
			st.loop = true
	if st == null:
		_status.text = "音乐加载失败"
		return
	_music_player.stream = st
	_music_player.play()
	_music_label.text = "▶ " + path.get_file()


func _toggle_music() -> void:
	if _music_player.stream == null:
		_status.text = "先加载音乐"
		return
	if _music_player.playing:
		_music_player.stop()
		_music_label.text = "Ⅱ " + _music_label.text
	else:
		_music_player.play()
		_music_label.text = "▶ " + _music_label.text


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
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.21, 0.27)
	sb.border_color = Color(0.58, 0.68, 0.76)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
	b.pressed.connect(cb)
	return b
