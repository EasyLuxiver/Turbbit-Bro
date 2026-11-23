extends CanvasLayer
## 音频调试全局面板：在正式流程的每个场景都保留（漫画→菜单→分镜→教学→比赛→结算）。
## 只在 project.godot 的 turbbit/audio_debug=true 时生效。

const LevelData = preload("res://scripts/systems/level_data.gd")
const SFX := [
	"rabbit_jump_01", "rabbit_jump_02", "rabbit_land", "turtle_leap",
	"turtle_dive", "turtle_surface", "splash_big_01", "splash_big_02",
	"catch", "hit_soft_01", "hit_soft_02", "hit_hard",
	"shark_tell", "shark_bite", "oxygen_low", "shift",
	"finish", "ui_confirm",
]
const EXTRA_SFX := [
	"ui_move", "ui_hover", "ui_back", "ui_pause", "ui_resume",
	"countdown", "zone_enter",
	"bird_screech", "bird_dive", "eel_zap", "net_drop", "sluice_creak",
	"rock_bump", "log_hit", "wall_hit", "octopus_slam", "puffer_puff",
	"crab_snap", "splash_small", "bubble", "oxygen_critical",
	"rescue_fail", "stamina_exhausted", "bonk", "result_sting", "fail_sting",
]
const MUSIC_SLOTS := [
	"comic", "menu", "intro", "tutorial",
	"zone1", "zone2", "zone3", "result", "fail",
	"amb_ocean", "amb_wind", "amb_dock", "amb_underwater",
]


const NAME_CN := {
	"rabbit_jump_01":"兔子起跳","rabbit_jump_02":"备用跳跃","rabbit_land":"兔子落壳",
	"turtle_leap":"乌龟跃起","turtle_dive":"乌龟下潜","turtle_surface":"乌龟上浮",
	"splash_big_01":"备用大水花","splash_big_02":"兔子落水","catch":"接住/救援",
	"hit_soft_01":"轻撞 1","hit_soft_02":"轻撞 2","hit_hard":"重撞",
	"shark_tell":"鲨鱼预警","shark_bite":"鲨鱼咬中","oxygen_low":"氧气低",
	"shift":"切人","finish":"冲线","ui_confirm":"按钮确认",
	"ui_move":"光标移动","ui_hover":"悬停","ui_back":"返回","ui_pause":"暂停",
	"ui_resume":"继续","countdown":"倒计时","zone_enter":"进入区域",
	"bird_screech":"海鸥叫","bird_dive":"海鸥俯冲","eel_zap":"鳗鱼电击",
	"net_drop":"货网落下","sluice_creak":"船闸","rock_bump":"撞礁",
	"log_hit":"撞浮木","wall_hit":"撞高墙","octopus_slam":"章鱼拍下",
	"puffer_puff":"河豚鼓气","crab_snap":"蟹钳","splash_small":"小水花",
	"bubble":"气泡","oxygen_critical":"氧气危险","rescue_fail":"救援失败",
	"stamina_exhausted":"体力耗尽","bonk":"撞壳","result_sting":"结算短乐",
	"fail_sting":"失败短乐",
	"comic":"开场漫画","menu":"主菜单","intro":"开场分镜","tutorial":"教学",
	"zone1":"第一区","zone2":"第二区","zone3":"第三区","result":"结算","fail":"失败",
	"amb_ocean":"海浪环境","amb_wind":"风声","amb_dock":"码头环境",
	"amb_underwater":"水下环境",
}

var _panel: PanelContainer
var _status: Label
var _stage_label: Label
var _flash_buttons := {}
var _current_label: Label
var _last_label: Label
var _current_text := "—"
var _last_text := "—"
var _slow_btn: Button
var _hazards_btn: Button
var _hazards_on := false
var _slow := false
var _tuned_scene := ""


func _ready() -> void:
	if not (bool(ProjectSettings.get_setting("turbbit/audio_debug", false)) \
			or OS.get_cmdline_user_args().has("--audio-debug")):
		queue_free()
		return
	layer = 150
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioManager.enable_debug()
	MusicManager.enable_debug()
	GameManager.audio_debug_god = true
	GameManager.test_no_best = true
	AudioManager.sound_played.connect(_on_sound_played)
	MusicManager.music_started.connect(_on_music_started)
	_build()
	set_process(true)


func _process(_d: float) -> void:
	var r := _race()
	if r != null:
		r.audio_debug_god = true
		if _tuned_scene != _scene_name():
			_tuned_scene = _scene_name()
			_hazards_on = false
			r.test_disable_hazards = true
		if _slow:
			Engine.time_scale = 0.5
	_stage_label.text = "当前：" + _scene_name()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.physical_keycode == KEY_F8 or event.keycode == KEY_F8):
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(1080, 10)
	_panel.custom_minimum_size = Vector2(500, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.07, 0.91)
	sb.border_color = Color(0.55, 0.75, 0.85, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	_panel.add_child(outer)
	_current_label = _label("当前：—", 20, Color(1.0, 0.84, 0.30))
	_last_label = _label("上一次：—", 16, Color(0.68, 0.76, 0.84))
	outer.add_child(_current_label)
	outer.add_child(_last_label)
	outer.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(478, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	box.add_child(_label("AUDIO DEBUG · 全流程", 22, Color(1.0, 0.84, 0.42)))
	_stage_label = _label("", 15, Color(0.8, 0.9, 0.96))
	box.add_child(_stage_label)
	box.add_child(_label("F8 隐藏面板 · 自动播放时会高亮音效行", 13,
		Color(0.65, 0.75, 0.84)))
	var flow := GridContainer.new()
	flow.columns = 4
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 4)
	box.add_child(flow)
	flow.add_child(_button("漫画", func() -> void: _goto("res://scenes/opening_comic.tscn")))
	flow.add_child(_button("菜单", func() -> void: _goto("res://scenes/menu.tscn")))
	flow.add_child(_button("分镜", func() -> void: _goto("res://scenes/intro.tscn")))
	flow.add_child(_button("教学", func() -> void: GameManager.start_tutorial()))
	flow.add_child(_button("比赛", func() -> void: GameManager.start_race()))
	flow.add_child(_button("结算", func() -> void: GameManager.finish_race()))
	flow.add_child(_button("失败", _goto_fail))
	flow.add_child(_button("下一阶段", _next_stage))
	var race_row := HBoxContainer.new()
	race_row.add_theme_constant_override("separation", 6)
	box.add_child(race_row)
	race_row.add_child(_button("下一组", _teleport_next))
	race_row.add_child(_button("Z2", func() -> void: _teleport(10000.0)))
	race_row.add_child(_button("Z3", func() -> void: _teleport(34000.0)))
	_hazards_btn = _button("危险 OFF", _toggle_hazards)
	_slow_btn = _button("慢速 1×", _toggle_slow)
	race_row.add_child(_hazards_btn)
	race_row.add_child(_slow_btn)
	race_row.add_child(_button("跳到终点", _jump_finish))
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	box.add_child(tools)
	tools.add_child(_button("打开音频目录", _open_folder))
	tools.add_child(_button("重载文件", _reload))
	tools.add_child(_button("重置角色", _reset_actors))

	box.add_child(_label("音效槽（外部文件可删/可换）", 16, Color(0.85, 0.9, 0.95)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 3)
	box.add_child(grid)
	for id in SFX + EXTRA_SFX:
		grid.add_child(_sfx_button(id))

	box.add_child(_label("音乐槽（music/<槽位>.ogg|wav|mp3）", 16, Color(0.85, 0.9, 0.95)))
	var mgrid := GridContainer.new()
	mgrid.columns = 2
	mgrid.add_theme_constant_override("h_separation", 6)
	mgrid.add_theme_constant_override("v_separation", 3)
	box.add_child(mgrid)
	for slot in MUSIC_SLOTS:
		mgrid.add_child(_music_button(slot))

	_status = _label("", 14, Color(0.62, 0.95, 1.0))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)


func _sfx_button(id: String) -> Button:
	var b := _button(id, func() -> void: _play(id))
	b.custom_minimum_size = Vector2(220, 28)
	b.add_theme_font_size_override("font_size", 13)
	_flash_buttons[id] = b
	_update_sfx_label(id, b)
	return b


func _update_sfx_label(id: String, b: Button) -> void:
	var cn := String(NAME_CN.get(id, id))
	b.tooltip_text = id
	if AudioManager.external_status(id) != "":
		b.text = cn + " [外]"
	elif AudioManager.has_sound(id):
		b.text = cn
	else:
		b.text = cn + " [缺]"


func _music_button(slot: String) -> Button:
	var b := _button(slot, func() -> void: _play_music(slot))
	b.custom_minimum_size = Vector2(220, 28)
	b.add_theme_font_size_override("font_size", 13)
	_flash_buttons["music:" + slot] = b
	var cn := String(NAME_CN.get(slot, slot))
	b.tooltip_text = slot
	if MusicManager.slot_status(slot) != "":
		b.text = cn + " [外]"
	else:
		b.text = cn + " [缺]"
	return b


func _play(id: String) -> void:
	AudioManager.play(id, -4.0, true)
	_status.text = "▶ " + String(NAME_CN.get(id, id))


func _play_music(slot: String) -> void:
	MusicManager.preview(slot)
	_status.text = "音乐 ▶ " + String(NAME_CN.get(slot, slot))


func _on_sound_played(id: String) -> void:
	_flash(id)
	_last_text = _current_text
	_current_text = String(NAME_CN.get(id, id))
	_refresh_pinned()
	_status.text = "▶ " + _current_text


func _on_music_started(slot: String) -> void:
	_flash("music:" + slot)
	_last_text = _current_text
	_current_text = "音乐：" + String(NAME_CN.get(slot, slot))
	_refresh_pinned()
	_status.text = "▶ " + _current_text


func _refresh_pinned() -> void:
	if _current_label != null:
		_current_label.text = "当前：" + _current_text
	if _last_label != null:
		_last_label.text = "上一次：" + _last_text


func _set_toggle(btn: Button, on: bool, text: String) -> void:
	if btn == null:
		return
	btn.text = text
	btn.modulate = Color(1.0, 0.82, 0.30) if on else Color.WHITE


func _flash(key: String) -> void:
	var b: Button = _flash_buttons.get(key)
	if b == null or not is_instance_valid(b):
		return
	b.modulate = Color(1.0, 0.82, 0.35)
	var tw := create_tween()
	tw.tween_property(b, "modulate", Color.WHITE, 0.45)


func _race() -> Node:
	var s := get_tree().current_scene
	if s != null and s.get("turtle") != null and s.get("hazard_groups") != null:
		return s
	return null


func _scene_name() -> String:
	var s := get_tree().current_scene
	if s == null:
		return "?"
	return String(s.scene_file_path).get_file().get_basename()


func _goto(path: String) -> void:
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(path)


func _goto_fail() -> void:
	var old := GameManager.audio_debug_god
	GameManager.audio_debug_god = false
	GameManager.finish_failure("OXYGEN_OUT")
	GameManager.audio_debug_god = old


func _next_stage() -> void:
	match _scene_name():
		"opening_comic": _goto("res://scenes/menu.tscn")
		"menu": _goto("res://scenes/intro.tscn")
		"intro": GameManager.start_tutorial()
		"tutorial": GameManager.start_race()
		"race", "race_audio_debug": GameManager.finish_race()
		"result", "fail": _goto("res://scenes/opening_comic.tscn")
		_: GameManager.start_race()


func _teleport(x: float) -> void:
	var r := _race()
	if r == null:
		return
	GameManager.accident_state = "NONE"
	GameManager.set_oxygen(GameManager.oxygen_capacity())
	r.turtle.reset(Vector2(x, r.surface_ref()))
	r.turtle.base_speed = float(r.current_zone.get("base_speed", 220.0))
	r.turtle.speed = r.turtle.base_speed
	r.rabbit.reset()
	r.rabbit.attach(r.turtle.get_mount_point())
	r.mount.reset()
	r.mount.mark_riding()
	r.camera.position = Vector2(x, 300.0)
	r.queue_redraw()
	_status.text = "传送到 x=%.0f" % x


func _teleport_next() -> void:
	var r := _race()
	if r == null:
		return
	var x: float = r.turtle.position.x
	var best := 1.0e18
	for g in r.hazard_groups:
		var gx: float = LevelData.group_start(g)
		if gx > x + 80.0 and gx < best:
			best = gx
	if best > 1.0e17:
		_status.text = "前面没有障碍了"
		return
	_teleport(best - 520.0)


func _toggle_hazards() -> void:
	var r := _race()
	if r == null:
		return
	_hazards_on = not _hazards_on
	r.test_disable_hazards = not _hazards_on
	_set_toggle(_hazards_btn, _hazards_on, "危险 " + ("ON" if _hazards_on else "OFF"))
	_status.text = "危险 %s（保护仍开）" % ("ON" if _hazards_on else "OFF")


func _toggle_slow() -> void:
	_slow = not _slow
	Engine.time_scale = 0.5 if _slow else 1.0
	_set_toggle(_slow_btn, _slow, "慢速 " + ("0.5×" if _slow else "1×"))
	_status.text = "速度 %.1f×" % Engine.time_scale


func _jump_finish() -> void:
	var r := _race()
	if r == null:
		return
	r.turtle.position.x = LevelData.WORLD_END - 2.0
	r.queue_redraw()


func _open_folder() -> void:
	if AudioManager.external_dir != "":
		OS.shell_open(AudioManager.external_dir)
		_status.text = "已打开：" + AudioManager.external_dir


func _reload() -> void:
	AudioManager.reload_external()
	MusicManager.reload()
	_status.text = "已重载外部 sfx/music"


func _reset_actors() -> void:
	var r := _race()
	if r != null and r.has_method("audio_debug_reset"):
		r.audio_debug_reset()
		_status.text = "已重置角色/事故"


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
	b.add_theme_font_size_override("font_size", 14)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.21, 0.27)
	sb.border_color = Color(0.58, 0.68, 0.76)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
	b.pressed.connect(cb)
	return b
