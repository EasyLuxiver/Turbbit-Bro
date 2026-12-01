extends Control
## 阶段 4 重设计 HUD：紧凑、内容自适应，不再有四块大面积空面板。
## 左上：SHIFT 当前控制 + 两个角色各自的“操控 / 待命·稳定”，
##       只有真的失衡时才出现一条“兔子失衡 18% / 乌龟倾覆风险 40%”。
## 右上：时间（mm:ss.t）、区域、进度。没有速度行，也没有固定总分（§七-9）。
## 左下：氧气 + 状态 + 分格条。右下不再有 0/3 面板（FEEL-24）。
## 底部中央：首次遇到某类障碍时教一次；干净通过/BRO PASS 短反馈。
## 数据全部来自 race 与 GameManager，不自己存副本。

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const Tuning = preload("res://scripts/systems/tuning.gd")
const LevelData = preload("res://scripts/systems/level_data.gd")
const RoleGlyphScript = preload("res://scripts/ui/role_glyph.gd")
const BroPortraitScript = preload("res://scripts/ui/bro_portrait.gd")
const StatusBarScript = preload("res://scripts/ui/status_bar.gd")
const RaceTrackScript = preload("res://scripts/ui/race_track.gd")

## REBUILD-05 C2：协作窗口。数值来自实测，不是拍的：
##   BRO DIVE 有效起跳距 = 80–300 px（`REBUILD05-B3.md`，178/180 通过）
##   BRO OLLIE 有效起跳距 = 150–260 px（`playful04-combo-windows.json`）
## 预警提前到 520 px：约 1.7–2.4 s，够看清再决定，不提前剧透更远的障碍。
const COOP_WARN_PX := 520.0
const DIVE_OPEN_PX := 300.0
const DIVE_CLOSE_PX := 80.0
const OLLIE_OPEN_PX := 260.0
const OLLIE_CLOSE_PX := 150.0

const PANEL_BG := Color(0.96, 0.90, 0.78, 1.0)
const PANEL_BORDER := Color(0.42, 0.29, 0.18, 1.0)
const TEXT := Color(0.23, 0.16, 0.10)
const MUTED := Color(0.47, 0.35, 0.23)
const GOLD := Color(1.0, 0.86, 0.35)
const GREEN := Color(0.45, 0.95, 0.6)
const AMBER := Color(1.0, 0.8, 0.3)
const RED := Color(1.0, 0.36, 0.3)
## 压在 60% 面板上的红字不能直接用 RED：亮天空透过面板后 RED 只有 ~3.6:1。
## 槽条/分格继续用饱和 RED，文字用这个浅一档的。实测见 PHASE-I-HUD-INTERACTION.md。
const RED_TEXT := Color(1.0, 0.80, 0.72)
const CYAN := Color(0.24, 0.72, 0.82)

var race: Node = null
## 2026-11-20：左上角改成两块方格，各有两条：失控 + 氧气 / 失控 + 体力。
var _sq_rabbit: PanelContainer
var _sq_turtle: PanelContainer
var _sq_rabbit_portrait: Control
var _sq_turtle_portrait: Control
var _last_control_ui := ""
## 状态卡样式只建一次；旧实现每帧 duplicate() 两个 StyleBox，
## 高 tick 探针会因此反复触发面板重排。
var _card_style_active: StyleBox
var _card_style_idle: StyleBox
var _last_card_style_control := ""
var _sq_rb_unstable: Control
var _sq_tu_unstable: Control

var _panels := {}
var _bottom_center: VBoxContainer

var control_label: Label
var rabbit_role: Label
var rabbit_status: Label
var rabbit_sleep_bar: ProgressBar
var turtle_sleep_bar: ProgressBar
var rabbit_coop: Label
var turtle_role: Label
var turtle_status: Label
var turtle_coop: Label
## REFINE-06 P1：角色图形 + 当前控制箭头 + 神游进度条。
## 名称之外再给形状（耳朵/壳）和位置标记，不看字也能分出谁是谁、谁在受控。
var rabbit_glyph: Control
var rabbit_portrait: Control
var turtle_portrait: Control
var turtle_glyph: Control
var rabbit_arrow: Label
var turtle_arrow: Label
var rabbit_drift_row: HBoxContainer
var rabbit_drift_bar: ProgressBar
var rabbit_drift_effect: Label
var turtle_drift_row: HBoxContainer
var turtle_drift_bar: ProgressBar
var turtle_drift_effect: Label
var rabbit_risk_row: HBoxContainer
var rabbit_risk_label: Label
var rabbit_risk_bar: ProgressBar
var turtle_risk_row: HBoxContainer
var turtle_risk_label: Label
var turtle_risk_bar: ProgressBar
## C2：协作时机条。只在 520 px 预警范围内出现，错过就消失，不常驻。
var coop_bar: ProgressBar

var time_label: Label
var zone_label: Label
var progress_label: Label
var _race_track
var _track_label: Label

## Phase O：食物加速状态。只在“加速中 / 前方有海藻”时出现，不做常驻空行。
var snack_label: Label
## CORE-FEEL-07 P1-C：食物接近时第二行，同时预告两种效果。
var snack_effect_label: Label
## 显示用的一行：把“兔子/乌龟”自动换成头像；上面的 Label 只留 .text 给测试。
var snack_row: HBoxContainer
var snack_effect_row: HBoxContainer

## FEEL-24：右下角 0/3 面板（BRO METER、默契/Showtime）已整体移除；
## FEEL-47 起三格 BRO METER 改由头顶短叹号 + 抱怨窗口表达。
## 旧标签不再声明，避免测试误以为 HUD 还有这一行。
var feedback_label: Label
var _api_box: VBoxContainer
var feedback_row: HBoxContainer
var feedback_portrait: Control
var hint_row: HBoxContainer
var hint_portrait: Control
var stamina_hint_label: Label
## PHASE-FIX：兄弟对话（小头像 + 短句）。
var bro_row: HBoxContainer
## 2026-11-29（制作人）：失控条满时像药水瓶炸开——HUD 上盖一层特效。
var _fx_layer: Control
var _bursts: Array = []
var _drift_full_prev := {"rabbit": false, "turtle": false}
var bro_panel: PanelContainer
var feedback_panel: PanelContainer
var hint_panel: PanelContainer
var prompt_panel: PanelContainer
var bro_portrait: Control
var bro_say_label: Label
var bro_say_t := 0.0
## 2026-12-01（制作人）：台词不许“随便乱触发、快速闪过”。
## 最短可读时长 2.8 s；播放不满 1 s 时新台词排队，不直接顶掉；同句 6 s 只出现一次。
const SAY_MIN_HOLD := 1.0
const SAY_DEDUPE_MS := 6000
const SAY_SHORT := 2.8
const SAY_LONG := 3.6
var _say_dur := 2.8
var _say_pending := ""
var _say_pending_who := ""
var _say_last_text := ""
var _say_last_ms := -100000
var hint_label: Label
var prompt_label: Label
var prompt_row: HBoxContainer
## FEEL-09 P1-A：按键图标行。重要指令必须能“看见要按哪个键”，
## 不只读一行字。三个键帽是高亮提示，不是可点击按钮。
var key_row: HBoxContainer
var keycap_panels := {}
var keycap_labels := {}
## 只在亮/暗状态变化时重建 StyleBox；否则每帧 duplicate 会拖慢高 tick 测试。
var keycap_lit := {}

var hint_text := ""
var hint_timer := 0.0
var feedback_text := ""
var feedback_kind := "clean"
var feedback_timer := 0.0
var prompt_text := ""
var prompt_timer := 0.0


func _ready() -> void:
	_hud_prof = OS.get_environment("PERFLOG") == "1"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var tl := _make_panel("tl")
	control_label = _label(tl, 18, GOLD)
	var rabbit_row := HBoxContainer.new()
	rabbit_row.add_theme_constant_override("separation", 8)
	tl.add_child(rabbit_row)
	rabbit_arrow = _label(rabbit_row, 18, GOLD)
	rabbit_arrow.text = ">"
	rabbit_arrow.visible = false
	rabbit_glyph = RoleGlyphScript.new()
	rabbit_glyph.role = "rabbit"
	rabbit_glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rabbit_row.add_child(rabbit_glyph)
	rabbit_portrait = BroPortraitScript.new()
	rabbit_portrait.role = "rabbit"
	rabbit_row.add_child(rabbit_portrait)
	rabbit_role = _label(rabbit_row, 18, TEXT)
	rabbit_status = _label(rabbit_row, 18, GREEN)
	rabbit_sleep_bar = _sleep_bar(rabbit_row)
	var rdr := _drift_row(tl, CYAN)
	rabbit_drift_row = rdr[0]
	rabbit_drift_bar = rdr[1]
	rabbit_drift_effect = rdr[2]
	# 协作机会单独一行、小一号字：塞进角色行会把英文面板撑到 404 px。
	rabbit_coop = _label(tl, 16, GOLD)
	rabbit_coop.visible = false
	var turtle_row := HBoxContainer.new()
	turtle_row.add_theme_constant_override("separation", 8)
	tl.add_child(turtle_row)
	turtle_arrow = _label(turtle_row, 18, GOLD)
	turtle_arrow.text = ">"
	turtle_arrow.visible = false
	turtle_glyph = RoleGlyphScript.new()
	turtle_glyph.role = "turtle"
	turtle_glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	turtle_row.add_child(turtle_glyph)
	turtle_portrait = BroPortraitScript.new()
	turtle_portrait.role = "turtle"
	turtle_row.add_child(turtle_portrait)
	turtle_role = _label(turtle_row, 18, TEXT)
	turtle_status = _label(turtle_row, 18, GREEN)
	turtle_sleep_bar = _sleep_bar(turtle_row)
	var tdr := _drift_row(tl, CYAN)
	turtle_drift_row = tdr[0]
	turtle_drift_bar = tdr[1]
	turtle_drift_effect = tdr[2]
	turtle_coop = _label(tl, 16, GOLD)
	turtle_coop.visible = false
	var rr := _risk_row(tl, CYAN)
	rabbit_risk_row = rr[0]
	rabbit_risk_label = rr[1]
	rabbit_risk_bar = rr[2]
	var trt := _risk_row(tl, AMBER)
	turtle_risk_row = trt[0]
	turtle_risk_label = trt[1]
	turtle_risk_bar = trt[2]
	# 协作时机条放在同一块状态区的最下面：不挡赛道，也不新增一块面板。
	coop_bar = ProgressBar.new()
	coop_bar.min_value = 0
	coop_bar.max_value = 100
	coop_bar.value = 0
	coop_bar.show_percentage = false
	coop_bar.custom_minimum_size = Vector2(120, 6)
	coop_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coop_bar.add_theme_stylebox_override("background",
		_bar_style(Color(0.12, 0.16, 0.2, 0.9)))
	coop_bar.add_theme_stylebox_override("fill", _bar_style(GOLD))
	coop_bar.visible = false
	tl.add_child(coop_bar)

	tl.visible = false
	_build_status_squares()

	var tr := _make_panel("tr")
	time_label = _label(tr, 29, TEXT)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	zone_label = _label(tr, 22, MUTED)
	zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	progress_label = _label(tr, 22, MUTED)
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# 顶部赛程：玩家 vs 魔法师。
	_race_track = RaceTrackScript.new()
	add_child(_race_track)
	_track_label = _label(self, 17, Color(1.0, 0.96, 0.84))
	_track_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_track_label.add_theme_color_override("font_outline_color",
		Color(0.06, 0.04, 0.03, 0.9))
	_track_label.add_theme_constant_override("outline_size", 4)

	var bl := _make_panel("bl")
	# FEEL-12 E：氧气改画在 TUBO 头顶三颗气泡；左下只保留食物加速状态。
	# 显示行会把角色名替换成头像，文字本身不再出现“兔子/乌龟”。
	snack_row = HBoxContainer.new()
	snack_row.add_theme_constant_override("separation", 6)
	bl.add_child(snack_row)
	snack_effect_row = HBoxContainer.new()
	snack_effect_row.add_theme_constant_override("separation", 6)
	bl.add_child(snack_effect_row)
	snack_label = _label(bl, 19, CYAN)
	snack_effect_label = _label(bl, 17, MUTED)
	snack_effect_label.visible = false
	snack_label.visible = false
	snack_row.visible = false
	snack_effect_row.visible = false

	# FEEL-24：右下角不再创建任何 0/3 面板。
	# 底部中央不挂面板：文字直接压在画面上，避免挡角色和障碍。
	_bottom_center = VBoxContainer.new()
	_bottom_center.alignment = BoxContainer.ALIGNMENT_END
	_bottom_center.add_theme_constant_override("separation", 4)
	add_child(_bottom_center)
	# 文本里点名的角色（乌龟/兔子/鲨鱼）不再念字，直接用头像代替。
	feedback_row = HBoxContainer.new()
	feedback_row.alignment = BoxContainer.ALIGNMENT_CENTER
	feedback_row.add_theme_constant_override("separation", 6)
	feedback_panel = _plain_panel()
	_bottom_center.add_child(feedback_panel)
	feedback_panel.add_child(feedback_row)
	# 2026-12-01（制作人）：反馈文字里的角色词会自动出头像，这里不再额外放一个，
	# 否则一条消息会出现两个兔子。
	feedback_portrait = null
	# 这两个 Label 只保留 .text/.visible 给旧测试查；显示走下面的头像行。
	_api_box = VBoxContainer.new()
	_api_box.visible = false
	add_child(_api_box)
	feedback_label = _label(_api_box, 26, GOLD)
	feedback_label.visible = false
	stamina_hint_label = _label(_bottom_center, 20, Color(1.0, 0.96, 0.84), true)
	stamina_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_overlay_label(stamina_hint_label, 20)
	stamina_hint_label.visible = false
	# 2026-11-29（制作人）：底部角色台词也套上和教学/结算同款的奶油圆角框，
	# 不再是一行裸字压在水面上。
	bro_panel = PanelContainer.new()
	var bro_sb := StyleBoxFlat.new()
	# 和对白/反馈/提示统一：深色半透明底，不是奶油白底。
	bro_sb.bg_color = Color(0.04, 0.07, 0.10, 0.42)
	bro_sb.set_corner_radius_all(10)
	bro_sb.content_margin_left = 10
	bro_sb.content_margin_right = 10
	bro_sb.content_margin_top = 3
	bro_sb.content_margin_bottom = 3
	bro_panel.add_theme_stylebox_override("panel", bro_sb)
	bro_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bottom_center.add_child(bro_panel)
	bro_row = HBoxContainer.new()
	bro_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bro_row.add_theme_constant_override("separation", 8)
	bro_panel.add_child(bro_row)
	# 2026-12-01（制作人）：底部台词统一不带头像（避免两个兔子同时出现）。
	bro_portrait = BroPortraitScript.new()
	bro_portrait.visible = false
	bro_say_label = _label(bro_row, 24, TEXT, true)
	# 奶油底上用深色字，不再描白边。
	if Locale.heading_font != null:
		bro_say_label.add_theme_font_override("font", Locale.heading_font)
	bro_say_label.add_theme_color_override("font_color",
		Color(1.0, 0.96, 0.84))
	bro_say_label.add_theme_color_override("font_outline_color",
		Color(0.02, 0.012, 0.006, 0.98))
	bro_say_label.add_theme_constant_override("outline_size", 7)
	bro_row.visible = false
	bro_panel.visible = false
	# 按键图标行：SHIFT / ↑ / ↓。只在有指令提示时出现，按文案高亮。
	key_row = HBoxContainer.new()
	key_row.alignment = BoxContainer.ALIGNMENT_CENTER
	key_row.add_theme_constant_override("separation", 8)
	_bottom_center.add_child(key_row)
	keycaps_entry("shift", "SHIFT")
	keycaps_entry("up", "↑")
	keycaps_entry("down", "↓")
	# FEEL-19：SPACE 只在主动救援提示里出现，不常驻。
	keycaps_entry("pop", "SPACE")
	keycap_panels["pop"].visible = false
	key_row.visible = false
	hint_row = HBoxContainer.new()
	hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_row.add_theme_constant_override("separation", 4)
	hint_panel = _plain_panel()
	_bottom_center.add_child(hint_panel)
	hint_panel.add_child(hint_row)
	hint_portrait = BroPortraitScript.new()
	hint_portrait.visible = false
	hint_label = _label(_api_box, 18, MUTED)
	hint_label.visible = false
	prompt_row = HBoxContainer.new()
	prompt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_row.add_theme_constant_override("separation", 6)
	prompt_panel = _plain_panel()
	_bottom_center.add_child(prompt_panel)
	prompt_panel.add_child(prompt_row)
	prompt_label = _label(_api_box, 22, CYAN)
	prompt_label.visible = false
	feedback_label.visible = false
	hint_label.visible = false
	prompt_label.visible = false

	GameManager.hint.connect(_on_hint)
	GameManager.feedback.connect(_on_feedback)
	GameManager.prompt.connect(_on_prompt)
	GameManager.bro_say.connect(_on_bro_say)
	Locale.language_changed.connect(_on_language_changed)
	_fx_layer = Control.new()
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_layer.draw.connect(_draw_bursts)
	add_child(_fx_layer)


func _process(delta: float) -> void:
	if hint_timer > 0.0:
		hint_timer = maxf(hint_timer - delta, 0.0)
	if feedback_timer > 0.0:
		feedback_timer = maxf(feedback_timer - delta, 0.0)
	if prompt_timer > 0.0:
		prompt_timer = maxf(prompt_timer - delta, 0.0)
	# 失控爆开：在 _process 里推进时间并重绘（画布只在被要求时重画）。
	for _bar in [rabbit_drift_bar, turtle_drift_bar]:
		if _bar == null:
			continue
		if not _bar.has_meta("burst_fx"):
			continue
		var fx2: Control = _bar.get_meta("burst_fx") as Control
		if fx2 == null:
			continue
		var bt: float = float(fx2.get_meta("t", 999.0))
		if bt < 0.55:
			fx2.set_meta("t", bt + delta)
			fx2.queue_redraw()
	if bro_say_t > 0.0:
		bro_say_t = maxf(bro_say_t - delta, 0.0)
		# 2026-11-29（制作人）：台词消失要有淡出，不是一下没。
		if bro_panel != null:
			bro_panel.modulate.a = clampf(bro_say_t / 0.25, 0.0, 1.0)
		if bro_say_t <= 0.0 and bro_row != null:
			bro_row.visible = false
			if bro_panel != null:
				bro_panel.visible = false
			if _say_pending != "":
				var pw := _say_pending_who
				var pt := _say_pending
				_say_pending = ""
				_show_say(pw, pt, Time.get_ticks_msec())
	if race == null or not is_instance_valid(race):
		return
	if race.turtle == null or race.rabbit == null:
		return
	# 2026-11-28：隔帧刷新会让“区域名”这类状态晚一帧（测试里会抓不到），
	# 先恢复每帧刷新；要省这 0.6 ms 的话得改成“值变了才刷”，不在这一轮做。
	_refresh()
	_layout()


var _hud_skip := false
## 只读一次环境变量，别每帧做系统调用。
var _hud_prof := false
var _hud_prof_n := 0
var _hud_prof_us := 0.0


func _refresh() -> void:
	var _t0 := Time.get_ticks_usec() if _hud_prof else 0
	# ---- 左上：控制权 + 双方状态 ----
	var cur: String = GameManager.current_control
	control_label.text = Locale.t("hud.control")
	# PHASE-FIX：角色行改用小头像，不再显示名字文本。
	rabbit_role.text = ""
	turtle_role.text = ""
	var rabbit_risk: int = race.rabbit_imbalance_pct()
	var turtle_risk: int = race.turtle_imbalance_pct()
	var rabbit_drift := _drift_state("rabbit")
	var turtle_drift := _drift_state("turtle")
	# 第二标识：谁受控，谁前面有金色箭头、图形外面有金圈。文字之外还有位置和形状。
	rabbit_arrow.visible = cur == "rabbit"
	turtle_arrow.visible = cur == "turtle"
	rabbit_glyph.level = _drift_level(rabbit_drift)
	rabbit_glyph.controlled = cur == "rabbit"
	turtle_glyph.level = _drift_level(turtle_drift)
	turtle_glyph.controlled = cur == "turtle"
	_update_sleep_bar(rabbit_sleep_bar, "rabbit")
	_update_sleep_bar(turtle_sleep_bar, "turtle")
	if cur == "rabbit":
		rabbit_status.text = _acting_text(_rabbit_action())
		rabbit_status.add_theme_color_override("font_color", GOLD)
		turtle_status.text = _standby_text(turtle_risk, turtle_drift)
		turtle_status.add_theme_color_override("font_color",
			_standby_color(turtle_risk, turtle_drift))
	else:
		turtle_status.text = _acting_text(_turtle_action())
		turtle_status.add_theme_color_override("font_color", GOLD)
		rabbit_status.text = _standby_text(rabbit_risk, rabbit_drift)
		rabbit_status.add_theme_color_override("font_color",
			_standby_color(rabbit_risk, rabbit_drift))
	_update_drift_bar(rabbit_drift_row, rabbit_drift_bar, race.rabbit_brain,
		rabbit_drift, cur == "rabbit")
	_check_drift_burst("rabbit", rabbit_drift_bar.value, rabbit_drift_bar)
	rabbit_drift_effect.text = _drift_effect("rabbit", cur == "rabbit")
	rabbit_drift_effect.add_theme_color_override("font_color",
		_drift_color(rabbit_drift))
	_update_drift_bar(turtle_drift_row, turtle_drift_bar, race.turtle_brain,
		turtle_drift, cur == "turtle")
	_check_drift_burst("turtle", turtle_drift_bar.value, turtle_drift_bar)
	turtle_drift_effect.text = _drift_effect("turtle", cur == "turtle")
	turtle_drift_effect.add_theme_color_override("font_color",
		_drift_color(turtle_drift))
	# 兔子在水里时，不管现在控的是谁，兔子那一行都必须是“落水 · 等接应”。
	# 显示“待命 · 稳定”会让玩家以为它还好好待在壳上。
	if GameManager.accident_state == "RABBIT_WATER":
		rabbit_status.text = Locale.state_name("WAITING_CATCH")
		rabbit_status.add_theme_color_override("font_color", RED_TEXT)

	# 失衡只在真的有风险时出现，百分比和条同时出现，不做两条永久空条。
	rabbit_risk_row.visible = rabbit_risk > 0 or GameManager.test_no_best
	rabbit_risk_label.text = Locale.t("hud.rabbit_risk", [rabbit_risk])
	rabbit_risk_label.add_theme_color_override("font_color", _risk_color(rabbit_risk))
	rabbit_risk_bar.value = rabbit_risk
	_set_bar_color(rabbit_risk_bar, _risk_color(rabbit_risk))
	turtle_risk_row.visible = turtle_risk > 0 or GameManager.test_no_best
	turtle_risk_label.text = Locale.t("hud.turtle_risk", [turtle_risk])
	turtle_risk_label.add_theme_color_override("font_color", _risk_color(turtle_risk))
	turtle_risk_bar.value = turtle_risk
	_set_bar_color(turtle_risk_bar, _risk_color(turtle_risk))
	_refresh_coop()

	# ---- 右上：当前区域名字（时间/进度改为顶部赛程）----
	time_label.visible = false
	progress_label.visible = false
	zone_label.text = Locale.t("hud.zone_%d" % int(race.zone_id()))
	zone_label.add_theme_font_size_override("font_size", 27)
	if _race_track != null:
		# 制作人：赛程条教学结束（正式比赛）后才显示。
		_race_track.visible = not GameManager.test_no_best
		var total := maxi(race.total_groups(), 1)
		var passed: int = race.passed_count()
		_race_track.progress = clampf(float(passed) / float(total), 0.0, 1.0)
		# 2026-11-28（制作人）：魔法师按自己的进度走在前面。
		_race_track.wizard = race.wizard_progress() 			if race.has_method("wizard_progress") else 1.0
		_race_track.caught = passed >= total
		_race_track.queue_redraw()
		if _track_label != null:
			_track_label.visible = false

	# ---- 左下：食物提示整块砍掉（制作人 2026-11-24：不要“跳得更高/够不到”）。
	# 氧气仍是 TUBO 头顶气泡；加速/高跳靠角色自身反馈表达。
	snack_row.visible = false
	snack_effect_row.visible = false
	snack_label.visible = false
	snack_effect_label.visible = false
	_panels["bl"].visible = false

	# FEEL-24：右下角不再常驻任何 0/3 计数。
	# ---- 底部中央：反馈 / 一次性教学 / 提示 ----
	feedback_label.visible = feedback_timer > 0.0
	feedback_label.text = feedback_text
	# 2026-12-01（制作人）：对白在显示时，不再同时弹即时反馈——避免两个头像叠在一起。
	var dialogue_on: bool = bro_panel != null and bro_panel.visible
	feedback_row.visible = feedback_label.visible and not dialogue_on
	if feedback_panel != null:
		feedback_panel.visible = feedback_row.visible
	if feedback_row.visible:
		var fb_src := feedback_text
		if fb_src == "" and feedback_kind == "shark":
			fb_src = "鲨鱼"
		_render_role_row(feedback_row, fb_src, 26,
			_feedback_color(feedback_kind), 34)
	_update_status_squares()
	if race.turtle.stamina_requires_release:
		stamina_hint_label.visible = true
		if race.input_held("down"):
			stamina_hint_label.text = Locale.t("hud.stamina_release")
		else:
			stamina_hint_label.text = Locale.t("hud.stamina_recover")
		stamina_hint_label.add_theme_color_override("font_color", RED_TEXT)
	elif race.turtle.stamina_recovering and race.turtle.stamina < 179.5:
		stamina_hint_label.visible = true
		stamina_hint_label.text = Locale.t("hud.stamina_recover")
		stamina_hint_label.add_theme_color_override("font_color", AMBER)
	else:
		stamina_hint_label.visible = false
	hint_label.visible = hint_timer > 0.0
	hint_label.text = hint_text
	hint_row.visible = hint_label.visible
	if hint_panel != null:
		hint_panel.visible = hint_row.visible
	if hint_row.visible:
		_render_role_row(hint_row, hint_text, 18, MUTED, 22)
	prompt_label.visible = prompt_timer > 0.0
	prompt_label.text = prompt_text
	prompt_row.visible = prompt_label.visible
	if prompt_panel != null:
		prompt_panel.visible = prompt_row.visible
		prompt_panel.modulate.a = 1.0
	if prompt_row.visible:
		_render_role_row(prompt_row, prompt_text, 22, CYAN, 26)
	var a := 1.0
	if prompt_timer > 0.0 and prompt_timer < 0.6:
		a = prompt_timer / 0.6
	prompt_row.modulate.a = a
	if _t0 != 0:
		_hud_prof_us += float(Time.get_ticks_usec() - _t0)
		_hud_prof_n += 1
		if _hud_prof_n >= 120:
			print("PERF hud_refresh=%.2fms" % (_hud_prof_us / 1000.0 / float(_hud_prof_n)))
			_hud_prof_us = 0.0
			_hud_prof_n = 0
	# 按键图标：只高亮这条提示真正用到的键。
	key_row.visible = prompt_label.visible and prompt_text != ""
	if key_row.visible:
		key_row.modulate.a = a
		var on_shift := prompt_text.contains("SHIFT")
		var on_up := prompt_text.contains("↑")
		var on_down := prompt_text.contains("↓")
		_set_keycap("shift", on_shift)
		_set_keycap("up", on_up)
		_set_keycap("down", on_down)
		# FEEL-22：只显示这条提示真正要按的键。三个键帽常驻会把底栏撑成键盘，
		# 反而盖住角色和当前动作。
		keycap_panels["shift"].visible = on_shift
		keycap_panels["up"].visible = on_up
		keycap_panels["down"].visible = on_down
		var space_on: bool = prompt_text.contains("SPACE")
		_set_keycap("pop", space_on)
		keycap_panels["pop"].visible = space_on
	# FEEL-09 P0-C：换手冷却时把 SHIFT 键帽压暗，避免“按了没反应”。
	var shift_cap: PanelContainer = keycap_panels.get("shift")
	if shift_cap != null:
		shift_cap.modulate.a = 0.62 if GameManager.shift_lock_t > 0.0 else 1.0


func _rabbit_action() -> String:
	if race.showtime_active:
		return Locale.state_name("SHOWTIME")
	if GameManager.accident_state == "RABBIT_WATER":
		return Locale.state_name("WAITING_CATCH")
	if race.mount.state == "AIRBORNE":
		return Locale.state_name("AIRBORNE")
	if race.rabbit_stun > 0.0:
		return Locale.state_name("STUNNED")
	if race.turtle.leap_active:
		return Locale.state_name("LEAPING")
	if race.rabbit.daze_time > 0.01:
		return Locale.state_name("RECOVERING")
	return Locale.state_name(race.rabbit.state)


func _turtle_action() -> String:
	if race.turtle.accident:
		return Locale.state_name("UNCONSCIOUS")
	if race.mount.state == "RESCUE_ACTIVE" or race.mount.state == "RESCUE_AIR":
		return Locale.state_name("RESCUING")
	if race.turtle.leap_active:
		return Locale.state_name("LEAPING")
	if race.turtle.diving:
		return Locale.state_name("DIVING")
	# CORE-FEEL-07C：掀翻期间先报“翻肚皮”，和壳的画面一致；翻完还在水里才报没入。
	if race.turtle.flip_t > 0.0:
		return Locale.state_name("BELLY_UP")
	if race.turtle.dunk_timer > 0.0:
		return Locale.state_name("DUNKED")
	if race.turtle.daze_time > 0.01:
		return Locale.state_name("RECOVERING")
	if race.turtle.speed > race.turtle.base_speed + 10.0:
		return Locale.state_name("BOOSTING")
	return Locale.state_name("CRUISING")


## 待命方不再永远显示“稳定”：神游进入 DISTRACTED 之后直接报状态，
## 玩家不用盯着壳边才知道伙伴开始走神。CALM 仍显示原来的稳定文案。
func _drift_state(who: String) -> String:
	var brain = race.rabbit_brain if who == "rabbit" else race.turtle_brain
	if brain == null:
		return "CALM"
	return String(brain.state_name())


## 待命文案：物理失衡优先（百分比单独一行），其次是神游阶段。
## “具体后果”紧挨在神游条右边（_drift_effect），不再挤进状态行。
func _standby_text(risk: int, drift_state: String) -> String:
	if risk > 0:
		return Locale.t("hud.standby_risk")
	if drift_state != "CALM":
		return Locale.t("hud.drift_" + drift_state.to_lower())
	return Locale.t("hud.standby_stable")


## 操控中的状态只写动作名。“回神中”和具体代价放在神游条右边，
## 恢复过程靠条在缩、数字在变好看得见，面板也不会被中英双语挤到超宽。
func _acting_text(action: String) -> String:
	return Locale.t("hud.acting", [action])


## 神游的“具体后果”：数字直接读角色控制器此刻真正生效的值（空中修正倍率、
## 身体偏移、巡航倍率、壳晃幅度），不是另算一套说明文字。
func _drift_effect(who: String, controlled: bool) -> String:
	if who == "rabbit":
		var air := int(round(race.rabbit.drift_air_scale() * 100.0))
		if controlled:
			return Locale.t("hud.drift_recover_rabbit", [air])
		var off: float = race.rabbit.drift_offset_amp_px()
		return Locale.t("hud.drift_effect_rabbit" if off >= 4.0
			else "hud.drift_effect_rabbit_light", [air])
	var cruise := int(round(race.turtle.drift_speed_scale(controlled) * 100.0))
	if controlled:
		return Locale.t("hud.drift_recover_turtle", [cruise])
	var bob: float = race.turtle.drift_bob_amp_px(controlled)
	return Locale.t("hud.drift_effect_turtle" if bob >= 4.0
		else "hud.drift_effect_turtle_light", [cruise])


## 阶段越深颜色越重：CALM 绿、DISTRACTED 琥珀、RESTLESS 橙、MISCHIEF 红。
## MISCHIEF 的红字带轻微脉动，和“稳定”不可能看混。
func _standby_color(risk: int, drift_state: String) -> Color:
	var c := _drift_color(drift_state)
	if drift_state == "MISCHIEF":
		c.a = 0.72 + 0.28 * absf(sin(Time.get_ticks_msec() * 0.008))
	if risk > 0 and drift_state == "CALM":
		return AMBER
	return c


func _drift_level(state: String) -> int:
	match state:
		"DISTRACTED":
			return 1
		"RESTLESS":
			return 2
		"MISCHIEF":
			return 3
	return 0


func _drift_color(state: String) -> Color:
	match state:
		"DISTRACTED":
			return AMBER
		"RESTLESS":
			return Color(1.0, 0.62, 0.25)
		"MISCHIEF":
			return RED_TEXT
	return GREEN


## 神游条只在真的有积累/恢复时出现；比例是“离失控还有多远”，不是倒计时秒数。
func _update_drift_bar(row: HBoxContainer, bar: ProgressBar, brain,
		state: String, controlled: bool) -> void:
	var drift := 0.0 if brain == null else float(brain.drift)
	row.visible = drift > 0.05
	if not row.visible:
		return
	bar.value = clampf(drift / Tuning.DRIFT_CAP * 100.0, 0.0, 100.0)
	var color := _drift_color(state)
	if state == "MISCHIEF" and not controlled:
		color.a = 0.70 + 0.30 * absf(sin(Time.get_ticks_msec() * 0.008))
	_set_bar_color(bar, color)


## C2：只报“前方最近的一组浮木/高墙”，且只在 520 px 内。
## 兔子起跳之后（AIRBORNE）窗口问题已经回答完了，保持“现在”直到通过，
## 不能因为距离继续缩小就翻成“已错过”——那会让玩家在连招中间收到相互矛盾的提示。
func _coop_target() -> Dictionary:
	if race == null or race.hazard_groups == null:
		return {}
	if bool(race.get("test_no_coop_hint")):
		return {}
	if GameManager.accident_state != "NONE":
		return {}
	var ms := String(race.mount.state)
	if ms in ["RESCUE_FALLING", "RESCUE_ACTIVE", "RESCUE_AIR", "RESCUING", "CARRYING"]:
		return {}
	var best: Dictionary = {}
	var best_d := 1.0e9
	for g in race.hazard_groups:
		var kind := String(g["kind"])
		if kind != "FLOATING_LOG" and kind != "HIGH_WALL":
			continue
		var key := String(g["group"])
		if bool(race.passed_groups.get(key, false)) \
				or bool(race.hit_groups.get(key, false)):
			continue
		var d: float = LevelData.group_start(g) - race.turtle.position.x
		# 障碍已经在身后（还没被记账）时不再提示；-30 留给“已错过”的最后一眼。
		if d < -30.0 or d > COOP_WARN_PX:
			continue
		if d < best_d:
			best_d = d
			best = g
	if best.is_empty():
		return {}
	var kind2 := String(best["kind"])
	var dive := kind2 == "FLOATING_LOG"
	var open_px: float = DIVE_OPEN_PX if dive else OLLIE_OPEN_PX
	var close_px: float = DIVE_CLOSE_PX if dive else OLLIE_CLOSE_PX
	var phase := "prepare"
	# AIRBORNE 已经是“起跳完成”的状态，窗口问题答完了；但只有兔子确实在为这组
	# 障碍起跳时才锁“现在”，否则远处随便跳一下也会把这组浮木点亮。
	if (ms == "AIRBORNE" and best_d <= open_px + 40.0) \
			or (best_d <= open_px and best_d >= close_px):
		phase = "now"
	elif best_d < close_px:
		phase = "missed"
	var span := COOP_WARN_PX - close_px
	var pct := clampf((COOP_WARN_PX - best_d) / span * 100.0, 0.0, 100.0)
	return {
		"group": String(best["group"]),
		"kind": kind2,
		"combo": Locale.t("combo.bro_dive" if dive else "combo.bro_ollie"),
		"actor": "rabbit" if dive else "turtle",
		"dist": best_d,
		"phase": phase,
		"pct": pct,
	}


func _refresh_coop() -> void:
	# REBUILD-05 G2：浮木下潜的第二拍。越过右缘后协作条已经收尾（组已过），
	# 所以这条提示单独占乌龟行，不重开时机条；松手（不再主动下潜）就消失。
	if race != null and race.has_method("dive_release_ready") \
			and race.dive_release_ready():
		coop_bar.visible = false
		rabbit_coop.visible = false
		turtle_coop.visible = true
		turtle_coop.text = "   " + Locale.t("hud.coop_release")
		turtle_coop.add_theme_color_override("font_color", GOLD)
		return
	var t := _coop_target()
	if t.is_empty():
		coop_bar.visible = false
		rabbit_coop.visible = false
		turtle_coop.visible = false
		return
	var combo: String = String(t["combo"])
	var phase: String = String(t["phase"])
	var now := phase == "now"
	# “准备”用灰蓝，有效窗口用金色，错过用浅红——三档一眼能分。
	var color := MUTED
	if now:
		color = GOLD
	elif phase == "missed":
		color = RED_TEXT
	coop_bar.visible = true
	coop_bar.value = float(t["pct"])
	_set_bar_color(coop_bar, color)
	# 机会写在角色自己那一行下面：位置说明是谁，文字只说明时机。
	# 另一方在有效窗口里标一句“配合”，不抢金色。
	var actor: String = String(t["actor"])
	var phase_text := "   " + Locale.t("hud.coop_" + phase, [combo])
	rabbit_coop.visible = actor == "rabbit" or now
	turtle_coop.visible = actor == "turtle" or now
	rabbit_coop.text = phase_text if actor == "rabbit" \
		else "   " + Locale.t("hud.coop_assist")
	turtle_coop.text = phase_text if actor == "turtle" \
		else "   " + Locale.t("hud.coop_assist")
	rabbit_coop.add_theme_color_override("font_color",
		color if actor == "rabbit" else MUTED)
	turtle_coop.add_theme_color_override("font_color",
		color if actor == "turtle" else MUTED)


func _risk_color(pct: int) -> Color:
	if pct >= 80:
		return RED_TEXT
	if pct >= 50:
		return Color(1.0, 0.80, 0.55)
	if pct >= 25:
		return AMBER
	return Color(0.66, 0.86, 1.0)


## 文本里点名利器的角色 → 换成头像；去掉文字里的角色名。
const ROLE_WORDS := {
	"rabbit": ["兔子", "TUBO", "Tubo"],
	# 制作人 2026-11-23：说“龟壳”的台词一律用龟壳头像；乌龟才是乌龟脸。
	"shell": ["小龟壳", "龟壳", "SHELL", "Shell"],
	"turtle": ["乌龟", "BITT", "Bitt"],
	"shark": ["鲨鱼群", "鲨鱼", "胖鲨", "瘦鲨", "老大", "SHARK", "Shark"],
}


## 一句里可以出现多个角色：文字段和头像段按顺序拼进同一个 HBox。
func _role_segments(text: String) -> Array:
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
					# 头像已经说明是谁，后面紧跟的“：”不再显示。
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


## 底部压在水面上的字：正式特殊字体 + 奶油描边，不加背景。
func _style_overlay_label(label: Label, min_size := 22) -> void:
	label.add_theme_font_size_override("font_size", maxi(min_size, 22))
	if Locale.heading_font != null:
		label.add_theme_font_override("font", Locale.heading_font)
	# 底部文字压在水面/天上：统一犬仓字体 + 黑色描边，不再用奶油描边。
	label.add_theme_color_override("font_outline_color",
		Color(0.02, 0.012, 0.006, 0.98))
	label.add_theme_constant_override("outline_size", 7)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 0)


func _render_role_row(row: HBoxContainer, text: String, font_size: int,
		color: Color, icon_px: float) -> void:
	# 2026-12-01（制作人）：底部三类文字统一——只用文字，不把角色名换成头像。
	# 之前这里会把“兔子/乌龟/龟壳”自动做成图标，导致同一条消息里出现两个头像，
	# 而且和对白行长得不一样。
	color = Color(1.0, 0.96, 0.84)
	if String(row.get_meta("src", "")) == text and Color(row.get_meta("col", Color())) == color:
		return
	row.set_meta("src", text)
	row.set_meta("col", color)
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	if text.strip_edges() == "":
		return
	var label := _label(row, font_size, color, true)
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_overlay_label(label, font_size)


func _feedback_color(kind: String) -> Color:
	match kind:
		"bro", "pop":
			return GOLD
		"hit", "shark":
			return RED_TEXT
		_:
			return CYAN


func _layout() -> void:
	var vp := get_viewport_rect().size
	if _race_track != null:
		var tw := minf(vp.x * 0.42, 700.0)
		_race_track.position = Vector2((vp.x - tw) * 0.5, 8.0)
		_race_track.size = Vector2(tw, 36.0)
	if _track_label != null:
		_track_label.position = Vector2((vp.x - 300.0) * 0.5, 40.0)
		_track_label.size = Vector2(300.0, 22.0)
	if _sq_rabbit != null:
		_sq_rabbit.position = Vector2(14, 14)
		_sq_rabbit.size = _sq_rabbit.get_combined_minimum_size()
	if _sq_turtle != null:
		# 两张状态卡的宽度会随语言变化（英文 UNSTABLE 比中文“失控”宽），
		# 不能写死 164 px 的偏移；按第一张卡的实际最小宽度接排，避免压住金框。
		var turtle_x := 14.0
		if _sq_rabbit != null:
			turtle_x = _sq_rabbit.position.x + _sq_rabbit.size.x + 10.0
		_sq_turtle.position = Vector2(turtle_x, 14)
		_sq_turtle.size = _sq_turtle.get_combined_minimum_size()
	for corner in _panels:
		var panel: PanelContainer = _panels[corner]
		if not panel.visible:
			continue
		var ms := panel.get_combined_minimum_size()
		panel.size = ms
		match corner:
			"tl":
				panel.position = Vector2(14, 14)
			"tr":
				panel.position = Vector2(vp.x - 14.0 - ms.x, 14)
			"bl":
				panel.position = Vector2(14, vp.y - 14.0 - ms.y)
			"br":
				panel.position = Vector2(vp.x - 14.0 - ms.x, vp.y - 14.0 - ms.y)
	var bc_size := _bottom_center.get_combined_minimum_size()
	_bottom_center.size = bc_size
	_bottom_center.position = Vector2((vp.x - bc_size.x) * 0.5,
		vp.y - 16.0 - bc_size.y)


## 2026-11-29（制作人）：底部所有台词统一用同一个奶油圆角框。
func _cream_panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.96, 0.88, 0.94)
	sb.border_color = Color(0.30, 0.22, 0.14, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 16
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.visible = false
	return p


## 2026-11-29（制作人）：即时反馈/提示不要白底——透明框，只留文字。
func _plain_panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.07, 0.10, 0.42)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.visible = false
	return p


func _on_bro_say(who: String, text: String) -> void:
	if bro_row == null:
		return
	# 文本被制作人砍掉时不要留一个空头像气泡。
	if text.strip_edges() == "":
		bro_row.visible = false
		if bro_panel != null:
			bro_panel.visible = false
		bro_say_t = 0.0
		_say_pending = ""
		_say_pending_who = ""
		return
	# 2026-12-01（制作人）：同一句 6 s 内不重复弹。
	var now := Time.get_ticks_msec()
	if text == _say_last_text and now - _say_last_ms < SAY_DEDUPE_MS:
		return
	# 正在播的台词不满 1 s 时先排队，不把玩家还没看到的句子顶走。
	if bro_say_t > 0.0 and bro_say_t > _say_dur - SAY_MIN_HOLD:
		_say_pending = text
		_say_pending_who = who
		return
	_show_say(who, text, now)


func _show_say(who: String, text: String, now: int) -> void:
	_say_pending = ""
	_say_pending_who = ""
	_say_last_text = text
	_say_last_ms = now
	# 乌龟台词是“龟壳”在说话：用龟壳头像，不用乌龟脸。
	bro_portrait.role = "shell" if who == "turtle" else who
	bro_say_label.text = text
	bro_row.visible = true
	if bro_panel != null:
		bro_panel.visible = true
		bro_panel.modulate.a = 1.0
	# 对白优先：立刻收掉即时反馈，避免两个头像同时出现。
	feedback_text = ""
	feedback_timer = 0.0
	if feedback_panel != null:
		feedback_panel.visible = false
	# 2026-11-29（制作人）：「被魔法切换了」这句要多停一会儿。
	var long_line := text.contains("魔法") or text.contains("MAGIC")
	_say_dur = SAY_LONG if long_line else SAY_SHORT
	bro_say_t = _say_dur


## 2026-11-29（制作人）：失控条满了就“爆开”——紫色药水特效。
func _check_drift_burst(who: String, value: float, bar: ProgressBar) -> void:
	var full := value >= 99.0
	if full and not bool(_drift_full_prev.get(who, false)) and bar != null:
		_start_bar_burst(bar)
	_drift_full_prev[who] = full


## 把爆开特效做成条的透明子控件：永远贴着条文，不受容器/画布坐标影响。
func _start_bar_burst(bar: ProgressBar) -> void:
	var fx: Control = null
	if bar.has_meta("burst_fx"):
		fx = bar.get_meta("burst_fx") as Control
	if fx == null:
		fx = Control.new()
		fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fx.set_meta("t", 999.0)
		var captured := fx
		fx.draw.connect(func() -> void: _draw_bar_burst(captured))
		bar.add_child(fx)
		bar.set_meta("burst_fx", fx)
	fx.set_meta("t", 0.0)
	fx.queue_redraw()


func _draw_bar_burst(fx: Control) -> void:
	var t: float = float(fx.get_meta("t", 999.0))
	if t >= 0.55:
		return
	var k := clampf(t / 0.55, 0.0, 1.0)
	var p := fx.size * 0.5
	var a := 1.0 - k
	draw_arc(p, 6.0 + 54.0 * k, 0.0, TAU, 26,
		Color(0.72, 0.45, 1.0, 0.75 * a), 3.5 * a + 0.5)
	draw_arc(p, 4.0 + 30.0 * k, 0.0, TAU, 20,
		Color(0.95, 0.85, 1.0, 0.55 * a), 2.0 * a + 0.4)
	for i in 8:
		var ang := float(i) * TAU / 8.0 + 0.3
		var dist := 10.0 + 46.0 * k
		draw_circle(p + Vector2(cos(ang), sin(ang)) * dist,
			(3.0 - 2.0 * k) * 1.2, Color(0.88, 0.74, 1.0, 0.85 * a))
	if t < 0.12:
		draw_circle(p, 10.0 * (1.0 - t / 0.12), Color(1, 0.96, 1, 0.8))


func _draw_bursts() -> void:
	pass


func _on_hint(text: String) -> void:
	# 2026-11-29（制作人）：二·提示类（龟壳提示）整类不要了。
	hint_text = ""
	hint_timer = 0.0


func _on_feedback(text: String, kind: String) -> void:
	# 2026-11-29：被静音的反馈（空串）直接不显示。
	if text.strip_edges() == "":
		feedback_text = ""
		feedback_timer = 0.0
		return
	feedback_text = text
	feedback_kind = kind
	# Showtime 奖励一行信息量大，0.75 s 读不完；给它 1.8 s。
	feedback_timer = 1.8 if text.contains("SHOWTIME") or text.contains("表演") \
		or text.contains("配合上了") or text.contains("CLICKED") else 0.75


func _on_prompt(text: String) -> void:
	# 2026-12-01（制作人）：空提示不显示（救场提示已按制作人要求删除）。
	if text.strip_edges() == "":
		prompt_text = ""
		prompt_timer = 0.0
		return
	prompt_text = _at_most_two_lines(text)
	# FEEL-09 P1-A：SHIFT / 连招提示在 1100 px 外就触发，3 s 会在障碍前
	# 2 s 就消失。给需要跨到障碍前的提示 5 s，单动作提示仍 3 s。
	var hold := 4.5
	if text.contains("SHIFT") or text.contains("浮木") or text.contains("高墙") \
			or text.contains("吊网") or text.contains("鳗鱼") \
			or text.contains("船闸") or text.contains("CARGO NET") \
			or text.contains("EEL") or text.contains("SLUICE"):
		hold = 6.5
	prompt_timer = hold


## FEEL-09 P1-A：一次提示最多两行。过长的单行在中间断开，
## 不在 26 个字里塞完整段说明。
func _at_most_two_lines(text: String) -> String:
	if text.contains("\n") or text.length() <= 40:
		return text
	var mid := text.length() / 2
	# 只在语义分隔处断行，绝不把 “SHIFT” 这类按键词劈开。
	for sep in [" → ", "，", "；", " - ", " "]:
		var cut := text.find(sep, maxi(mid - 10, 0))
		if cut >= 0 and cut <= mid + 14:
			var after: int = cut + String(sep).length()
			return text.substr(0, after).strip_edges() + "\n" \
				+ text.substr(after).strip_edges()
	return text


func keycaps_entry(id: String, text: String) -> void:
	# 制作人 2026-11-22：SPACE/SHIFT/↑/↓ 都不要键帽底板，只留文字。
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var lab := Label.new()
	lab.text = text
	lab.add_theme_font_size_override("font_size", 22)
	if Locale.heading_font != null:
		lab.add_theme_font_override("font", Locale.heading_font)
	lab.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
	lab.add_theme_color_override("font_outline_color", Color(0.02, 0.012, 0.006, 0.98))
	lab.add_theme_constant_override("outline_size", 5)
	panel.add_child(lab)
	key_row.add_child(panel)
	keycap_panels[id] = panel
	keycap_labels[id] = lab


func _set_keycap(id: String, lit: bool) -> void:
	if bool(keycap_lit.get(id, false)) == lit:
		return
	keycap_lit[id] = lit
	var panel: PanelContainer = keycap_panels.get(id)
	var lab: Label = keycap_labels.get(id)
	if panel == null or lab == null:
		return
	# 没有键帽底板了：只切换文字颜色，不重建/重绘任何背景框。
	lab.add_theme_color_override("font_color",
		GOLD if lit else Color(1.0, 0.96, 0.82))


func _on_language_changed(_code: String) -> void:
	# 旧语言的文字不能残留到新语言里。
	hint_timer = 0.0
	feedback_timer = 0.0
	prompt_timer = 0.0
	hint_text = ""
	feedback_text = ""
	prompt_text = ""


func _active_card_style() -> StyleBoxFlat:
	var base: StyleBox = UiTheme.card_style()
	var box: StyleBoxFlat = base as StyleBoxFlat
	box = box.duplicate() if box != null else StyleBoxFlat.new()
	box.border_color = Color(1.0, 0.76, 0.22)
	box.set_border_width_all(4)
	box.bg_color = Color(1.0, 0.96, 0.84)
	# 金边外发光：让“当前操控”在 720p 也能一眼扫到。
	box.shadow_color = Color(1.0, 0.78, 0.28, 0.55)
	box.shadow_size = 7
	box.shadow_offset = Vector2.ZERO
	return box


func _build_status_squares() -> void:
	_sq_rabbit = _status_square("rabbit")
	_sq_turtle = _status_square("turtle")
	_sq_rabbit_portrait = _sq_rabbit.get_meta("portrait")
	_sq_turtle_portrait = _sq_turtle.get_meta("portrait")
	_card_style_active = _active_card_style()
	_card_style_idle = UiTheme.card_style()
	var parts := [
		[_sq_rabbit, "rabbit"], [_sq_turtle, "turtle"],
	]
	# 制作人 2026-11-23：氧气气泡跟着兔子头顶、体力条跟着乌龟下方，
	# 左上卡片只保留“失控”这一行。
	_sq_rb_unstable = _square_bar(_sq_rabbit, "hud.unstable")
	_sq_tu_unstable = _square_bar(_sq_turtle, "hud.unstable")


func _status_square(who: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.card_style())
	panel.custom_minimum_size = Vector2(164, 72)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	box.add_child(head)
	var portrait = BroPortraitScript.new()
	portrait.role = who
	portrait.custom_minimum_size = Vector2(30, 30)
	head.add_child(portrait)
	panel.set_meta("portrait", portrait)
	# 不在卡片里写“兔子/乌龟”：头像 + 当前操控金圈已经说明是谁。
	return panel


func _square_bar(panel: PanelContainer, label_key: String) -> Control:
	var box: VBoxContainer = panel.get_child(0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var lab := _label(row, 18, MUTED)
	lab.text = Locale.t(label_key)
	lab.custom_minimum_size = Vector2(30, 0)
	var bar = StatusBarScript.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(bar)
	return bar


func _update_status_squares() -> void:
	if race == null or not is_instance_valid(race):
		return
	var rb_unstable: float = race.sleep_value("rabbit") if race.has_method("sleep_value") else 0.0
	var tu_unstable: float = race.sleep_value("turtle") if race.has_method("sleep_value") else 0.0
	_sq_rb_unstable.set_state(rb_unstable, 0.0,
		RED if rb_unstable >= 70.0 else Color(0.62, 0.84, 0.66))
	_sq_tu_unstable.set_state(tu_unstable, 0.0,
		RED if tu_unstable >= 70.0 else Color(0.62, 0.84, 0.66))
	var cur: String = GameManager.current_control
	if cur != _last_card_style_control:
		if _card_style_active == null:
			_card_style_active = _active_card_style()
		if _card_style_idle == null:
			_card_style_idle = UiTheme.card_style()
		if _sq_rabbit != null:
			_sq_rabbit.add_theme_stylebox_override("panel",
				_card_style_active if cur == "rabbit" else _card_style_idle)
			_sq_rabbit.modulate = Color.WHITE if cur == "rabbit" \
				else Color(0.76, 0.79, 0.84)
		if _sq_turtle != null:
			_sq_turtle.add_theme_stylebox_override("panel",
				_card_style_active if cur == "turtle" else _card_style_idle)
			_sq_turtle.modulate = Color.WHITE if cur == "turtle" \
				else Color(0.76, 0.79, 0.84)
		_last_card_style_control = cur
	if _sq_rabbit_portrait != null:
		_sq_rabbit_portrait.controlled = cur == "rabbit"
		_sq_rabbit_portrait.modulate = Color(1.15, 1.10, 1.0) if cur == "rabbit" else Color(0.72, 0.72, 0.72)
	if _sq_turtle_portrait != null:
		_sq_turtle_portrait.controlled = cur == "turtle"
		_sq_turtle_portrait.modulate = Color(1.15, 1.10, 1.0) if cur == "turtle" else Color(0.72, 0.72, 0.72)
	if _last_control_ui != "" and _last_control_ui != cur:
		var p: Control = _sq_rabbit_portrait if cur == "rabbit" else _sq_turtle_portrait
		if p != null:
			p.pivot_offset = p.size * 0.5
			var tw := create_tween()
			tw.tween_property(p, "scale", Vector2(1.16, 1.16), 0.12)
			tw.tween_property(p, "scale", Vector2(1.0, 1.0), 0.18)
	_last_control_ui = cur


func _make_panel(corner: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.card_style())
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	_panels[corner] = panel
	return box


## 神游进度：100×4 的细条 + 18 px 的后果文字（满值状态下面板仍 <= 8% 面积）。
## 不做“还剩几秒”的数字，避免变成倒计时压力；条 + 数字放在同一行，
## 玩家一眼就能把“程度”和“具体代价”对上。
func _drift_row(parent: VBoxContainer, fill: Color) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(100, 4)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", _bar_style(Color(0.12, 0.16, 0.2, 0.9)))
	bar.add_theme_stylebox_override("fill", _bar_style(fill))
	row.add_child(bar)
	var effect := _label(row, 18, fill)
	row.visible = false
	return [row, bar, effect]


## 返回 [行, 标签, 条]；GDScript 不能通过参数把新建节点传回调用方。
func _risk_row(parent: VBoxContainer, fill: Color) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var label := _label(row, 18, fill)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(96, 8)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", _bar_style(Color(0.12, 0.16, 0.2, 0.9)))
	bar.add_theme_stylebox_override("fill", _bar_style(fill))
	row.add_child(bar)
	row.visible = false
	return [row, label, bar]


func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	return style


func _set_bar_color(bar: ProgressBar, color: Color) -> void:
	bar.add_theme_stylebox_override("fill", _bar_style(color))


func _update_sleep_bar(bar: ProgressBar, who: String) -> void:
	if bar == null or race == null or not race.has_method("sleep_value"):
		return
	var v: float = race.sleep_value(who)
	bar.value = v
	bar.visible = v > 0.5
	var col: Color = CYAN
	var stage: int = race.sleep_stage(who)
	if stage >= 2:
		col = RED
	elif stage == 1:
		col = AMBER
	# 只在阶段变化时重建 StyleBox，避免每帧分配拖慢高 tick 探针。
	if int(bar.get_meta("sleep_stage", -1)) != stage:
		bar.set_meta("sleep_stage", stage)
		bar.add_theme_stylebox_override("fill", _bar_style(col))
	# 走神期间条轻微脉动：不改数值，只提醒“压力还在”。
	if stage >= 1:
		var pulse := 0.72 + 0.28 * absf(sin(Time.get_ticks_msec() * 0.005))
		bar.modulate = Color(1, 1, 1, pulse)
	else:
		bar.modulate = Color.WHITE


func _sleep_bar(parent: Container) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(42, 4)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background",
		_bar_style(Color(0.12, 0.16, 0.2, 0.9)))
	bar.add_theme_stylebox_override("fill", _bar_style(CYAN))
	bar.visible = false
	parent.add_child(bar)
	return bar


func _label(parent: Control, font_size: int, color: Color,
		overlay := false) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	# 纸卡上的字不再加 2 px 黑投影：小字号会读成重影。
	# 只有直接压在水面上的底部文字保留 1 px 投影来保证对比度。
	if overlay:
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(label)
	return label
