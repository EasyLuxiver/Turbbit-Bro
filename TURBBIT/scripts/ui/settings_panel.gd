extends Control
## 设置页：使用制作人的设置包（底/云/显示/音乐/音效/语言/音量条/滑块/左右箭头/关闭）。

signal closed

const BASE := preload("res://assets/menu/settings/base.png")
const CLOUD0 := preload("res://assets/menu/settings/cloud0.png")
const CLOUD1 := preload("res://assets/menu/settings/cloud1.png")
const CLOUD2 := preload("res://assets/menu/settings/cloud2.png")
const LAB_MUSIC := preload("res://assets/menu/settings/music.png")
const LAB_SFX := preload("res://assets/menu/settings/sfx.png")
const LAB_LANG := preload("res://assets/menu/settings/language.png")
const LAB_DISPLAY := preload("res://assets/menu/settings/display.png")
const CLOSE := preload("res://assets/menu/settings/close.png")
const ARROW_L := preload("res://assets/menu/settings/arrow_l.png")
const ARROW_R := preload("res://assets/menu/settings/arrow_r.png")
const ArtSlider := preload("res://scripts/ui/art_slider.gd")

const CLOSE_REGION := Rect2(1532, 11, 294, 265)
const SFX_BAR := Rect2(703, 260, 747, 38)
const MUSIC_BAR := Rect2(703, 451, 747, 38)
const AL := Rect2(730, 616, 59, 79)
const AR := Rect2(1407, 622, 65, 77)
const ROW_SHIFT := 196.0
const LANG_LABEL := Rect2(422, 575, 184, 154)
const DISPLAY_LABEL := Rect2(434, 773, 176, 160)
const MUSIC_LABEL := Rect2(451, 408, 131, 125)
const SFX_LABEL := Rect2(442, 160, 181, 191)

var _sfx_slider: Control
var _music_slider: Control
var _lang_value: Label
var _disp_value: Label
var _buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_sfx_slider = ArtSlider.new()
	add_child(_sfx_slider)
	_sfx_slider.changed.connect(func(v: float) -> void:
		AudioManager.set_sfx_volume(v))
	_music_slider = ArtSlider.new()
	add_child(_music_slider)
	_music_slider.changed.connect(func(v: float) -> void:
		MusicManager.set_music_volume(v))
	_sfx_slider.set_silent(_bus_linear("SFX"))
	_music_slider.set_silent(_bus_linear("Music"))
	_lang_value = _value_label()
	_disp_value = _value_label()
	_make_button(AL, func() -> void: Locale.toggle_language())
	_make_button(AR, func() -> void: Locale.toggle_language())
	_make_button(Rect2(AL.position.x, AL.position.y + ROW_SHIFT, AL.size.x, AL.size.y),
		func() -> void: _toggle_fullscreen(-1))
	_make_button(Rect2(AR.position.x, AR.position.y + ROW_SHIFT, AR.size.x, AR.size.y),
		func() -> void: _toggle_fullscreen(1))
	_make_button(CLOSE_REGION, func() -> void: closed.emit())
	resized.connect(_layout)
	_layout()
	_update_values()


func _bus_linear(name: String) -> float:
	var i := AudioServer.get_bus_index(name)
	if i < 0:
		return 0.65
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(i)), 0.0, 1.0)


func _value_label() -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", Color(0.24, 0.16, 0.09))
	add_child(l)
	return l


func _make_button(r: Rect2, cb: Callable) -> void:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.pressed.connect(cb)
	add_child(b)
	b.set_meta("art_rect", r)
	_buttons.append(b)


func _layout() -> void:
	var vp := size
	if vp.x < 2.0:
		return
	var sc := vp.x / 1920.0
	for b in _buttons:
		var r: Rect2 = b.get_meta("art_rect")
		b.position = r.position * sc
		b.size = r.size * sc
	if _sfx_slider != null:
		_sfx_slider.position = SFX_BAR.position * sc
		_sfx_slider.size = SFX_BAR.size * sc
	if _music_slider != null:
		_music_slider.position = MUSIC_BAR.position * sc
		_music_slider.size = MUSIC_BAR.size * sc
	_place_label(_lang_value, Vector2(1098, 656) * sc, 34 * sc)
	_place_label(_disp_value, Vector2(1098, 852) * sc, 30 * sc)
	_update_values()


func _place_label(l: Label, center: Vector2, fs: float) -> void:
	if l == null:
		return
	l.size = Vector2(560 * (size.x / 1920.0), fs * 2.2)
	l.position = center - l.size * 0.5
	l.add_theme_font_size_override("font_size", maxi(14, int(fs)))
	if Locale.heading_font != null:
		l.add_theme_font_override("font", Locale.heading_font)


func _update_values() -> void:
	if _lang_value != null:
		_lang_value.text = "简体中文" if Locale.language == "zh" else "ENGLISH"
	if _disp_value != null:
		_disp_value.text = Locale.t("settings.fullscreen_on" if Locale.fullscreen
			else "settings.fullscreen_off")


func _toggle_fullscreen(_dir: int) -> void:
	Locale.toggle_fullscreen()
	_update_values()


func _draw() -> void:
	var sc := size.x / 1920.0
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.06, 0.35))
	draw_texture_rect(BASE, Rect2(Vector2(187, 25) * sc,
		Vector2(1546, 1036) * sc), false)
	draw_texture_rect(CLOUD2, Rect2(Vector2(61, 59) * sc, Vector2(953, 424) * sc), false)
	draw_texture_rect(CLOUD0, Rect2(Vector2(782, 404) * sc, Vector2(1034, 356) * sc), false)
	draw_texture_rect(CLOUD1, Rect2(Vector2(366, 632) * sc, Vector2(414, 199) * sc), false)
	draw_texture_rect(LAB_SFX, Rect2(SFX_LABEL.position * sc, SFX_LABEL.size * sc), false)
	draw_texture_rect(LAB_MUSIC, Rect2(MUSIC_LABEL.position * sc, MUSIC_LABEL.size * sc), false)
	draw_texture_rect(LAB_LANG, Rect2(LANG_LABEL.position * sc, LANG_LABEL.size * sc), false)
	draw_texture_rect(LAB_DISPLAY, Rect2(DISPLAY_LABEL.position * sc, DISPLAY_LABEL.size * sc), false)
	draw_texture_rect(CLOSE, Rect2(CLOSE_REGION.position * sc, CLOSE_REGION.size * sc), false)
	for row in [0.0, ROW_SHIFT]:
		draw_texture_rect(ARROW_L,
			Rect2(Vector2(AL.position.x, AL.position.y + row) * sc, AL.size * sc), false)
		draw_texture_rect(ARROW_R,
			Rect2(Vector2(AR.position.x, AR.position.y + row) * sc, AR.size * sc), false)
