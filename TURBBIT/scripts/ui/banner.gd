extends CanvasLayer
## 大字反馈（事故 / 接人 / Showtime）。小提示由 HUD 的预警条负责。

var label: Label
var row: HBoxContainer
var timer := 0.0
var _last_src := ""
var _last_color := Color()

const BroPortraitScript = preload("res://scripts/ui/bro_portrait.gd")
const ROLE_WORDS := {
	"rabbit": ["兔子", "TUBO", "Tubo"],
	"shell": ["小龟壳", "龟壳", "SHELL", "Shell"],
	"turtle": ["乌龟", "BITT", "Bitt"],
	"shark": ["鲨鱼群", "鲨鱼", "胖鲨", "瘦鲨", "老大", "SHARK", "Shark"],
}


func _ready() -> void:
	label = Label.new()
	add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_top = 40.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.text = ""
	label.visible = false
	row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	add_child(row)

	GameManager.accident.connect(_on_accident)
	GameManager.pickup_success.connect(_on_pickup)
	GameManager.rescue_done.connect(_on_rescue)
	GameManager.center_message.connect(_on_center)


func _process(delta: float) -> void:
	if timer > 0.0:
		timer -= delta
		if timer <= 0.0:
			label.text = ""
	_render()
	row.size = row.get_combined_minimum_size()
	var vp: Vector2 = get_viewport().get_visible_rect().size
	row.position = Vector2((vp.x - row.size.x) * 0.5, 40.0)


func show_text(text: String, color: Color, seconds: float = 2.0) -> void:
	label.text = text
	label.add_theme_color_override("font_color", color)
	timer = seconds


## 大字里点到角色也换头像；其它文字照原样。
func _render() -> void:
	var src := label.text
	if src == _last_src and label.get_theme_color("font_color") == _last_color:
		return
	_last_src = src
	_last_color = label.get_theme_color("font_color")
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	if src.strip_edges() == "":
		return
	for seg in _segments(src):
		if String(seg[0]) == "icon":
			var portrait = BroPortraitScript.new()
			# 龟壳是横图，给宽一点的框才看得清；兔/龟圆头像仍是 40x40。
			portrait.custom_minimum_size = Vector2(56, 44) if String(seg[1]) == "shell" else Vector2(40, 40)
			portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			portrait.role = String(seg[1])
			row.add_child(portrait)
		else:
			var l := Label.new()
			l.text = String(seg[1])
			l.add_theme_font_size_override("font_size", 40)
			l.add_theme_color_override("font_color", _last_color)
			l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
			l.add_theme_constant_override("shadow_offset_x", 2)
			l.add_theme_constant_override("shadow_offset_y", 2)
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(l)


func _segments(text: String) -> Array:
	var segs: Array = []
	var i := 0
	var start := 0
	while i < text.length():
		var hit := ""
		for role in ROLE_WORDS:
			for w in ROLE_WORDS[role]:
				if text.substr(i, String(w).length()) == String(w):
					hit = role
					if i > start:
						segs.append(["text", text.substr(start, i - start)])
					segs.append(["icon", role])
					i += String(w).length()
					# 头像已经说明是谁，紧跟的冒号不再显示。
					if i < text.length() and text.substr(i, 1) in ["：", ":"]:
						i += 1
						if i < text.length() and text.substr(i, 1) == " ":
							i += 1
					start = i
					break
			if hit != "":
				break
		if hit == "":
			i += 1
	if start < text.length():
		segs.append(["text", text.substr(start)])
	return segs


func _on_center(text: String, color: Color) -> void:
	show_text(text, color, 1.8)


func _on_accident(reason: String) -> void:
	# CORE-FEEL-08 P0-B：轻/重两种事故在呼吸感上也要分得开——
	# 轻撞是琥珀色、1.2 s；落水/没气这类重事故是红色、2.0 s。
	# 文字本身已经说了发生了什么，这里只补“有多重”，不改文案。
	var severe: bool = GameManager.accident_severity(reason) == "severe"
	show_text(_accident_text(reason),
		Color(1.0, 0.45, 0.3) if severe else Color(1.0, 0.78, 0.35),
		2.0 if severe else 1.2)


func _on_pickup() -> void:
	show_text(Locale.t("banner.pickup"), Color(0.4, 1.0, 0.5))


func _on_rescue() -> void:
	show_text(Locale.t("banner.rescue"), Color(0.6, 0.9, 1.0))


func _accident_text(reason: String) -> String:
	var id: String = ACCIDENT_IDS.get(reason, "")
	return Locale.t(id) if id != "" else reason


const ACCIDENT_IDS := {
	"RABBIT_SLIP": "banner.slip",
	"RABBIT_WATER": "banner.water",
	"RABBIT_AIR": "banner.water",
	"RABBIT_STUN": "banner.stun",
	"RABBIT_HIT": "banner.hit",
	"TURTLE_REEF": "banner.reef",
	"OXYGEN_OUT": "banner.oxygen",
}
