extends Node
## 统一文本管理：简体中文 / English。
## 首次启动默认中文，玩家选择写入 user://settings.json 并立即生效。
## 所有玩家可见文本一律走这里的稳定 ID，不在场景里散落硬编码字符串。

signal quality_changed(mode: int)
signal language_changed(language: String)

const SETTINGS_PATH := "user://settings.json"
const LANGUAGES := ["zh", "en"]
const DEFAULT_LANGUAGE := "zh"

var language: String = DEFAULT_LANGUAGE
var fullscreen := false
## 画质：0 自动（按帧率降级） / 1 高 / 2 低。设置页「显示」里可切。
var quality := 0
## 2026-11-28：音量和画质一样要记住，否则重启回到默认（网页版尤其明显）。
var sfx_volume := 0.65
var music_volume := 0.65
var _web_theme: Theme = null
var heading_font: Font = null


func _ready() -> void:
	_load()
	# 取证用语言覆盖：--lang=en / --lang=zh，只改本次运行，不写回玩家设置。
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--lang="):
			var code := s.substr(7)
			if code in LANGUAGES:
				language = code
	_apply_display()
	# 制作人 2026-11-24 提供的新字体：荆南圆体（KeinannMaruPOP，猫啃网）。
	# 所有平台统一当默认字体 + 标题字体；Web 没有系统字体回退，必须打包。
	# CanvasLayer 会截断主题继承，所以额外给 CanvasLayer 下的根 Control 直接装主题。
	# 2026-11-28（制作人）：之前用的「JP 圆体」子集缺 8 个常用字（闻/饭/团/香/饿/诶/问/质），
	# 缺字会掉到别的字体上，同一句台词里出现两种笔画。改成用**同一家族的完整版**
	# けいなんポップ体（20,550 字）切子集：全游戏只有一套字形。
	# 想换回圆体：把下面这行换回 KeinannMaruPOP-Turbbit.ttf 即可（文件还在）。
	var font := load("res://assets/fonts/KeinannPOP-Turbbit.ttf") as Font
	if font != null:
		# 2026-11-25：荆南圆体是子集，缺字（如「奇」）用思源补上，
		# 否则新台词会变豆腐块。思源子集是按当前全部文案重新生成的。
		var noto := load("res://assets/fonts/NotoSansSC-Turbbit.otf") as Font
		# 2026-11-28（制作人）：「问 / 质」这些字主字体（JP 圆体子集）里没有，
		# 掉到思源上字形就不一样。这里先挂一层「荆南 pop 补字」（同一设计师），
		# 只有它也缺的字才轮到思源。
		if font is FontFile and noto != null:
			(font as FontFile).fallbacks = [noto]
		heading_font = font
		ThemeDB.fallback_font = font
		_web_theme = Theme.new()
		_web_theme.default_font = font
		get_tree().root.theme = _web_theme
		if not get_tree().node_added.is_connected(_web_node_added):
			get_tree().node_added.connect(_web_node_added)


## 2026-11-28（制作人）：所有 UI 按钮统一给一个点击反馈音（ui_move）。
func _play_click() -> void:
	if AudioManager != null and AudioManager.has_method("play"):
		AudioManager.play("ui_move", -9.0)


func _web_node_added(node: Node) -> void:
	# 所有 Button 都挂点击音，只挂一次。
	if node is Button:
		var b := node as Button
		if not b.has_meta("click_sfx"):
			b.set_meta("click_sfx", true)
			b.pressed.connect(_play_click)
	if _web_theme == null or not (node is Control):
		return
	if node.get_parent() is CanvasLayer:
		(node as Control).theme = _web_theme


func set_language(code: String) -> void:
	if code not in LANGUAGES:
		return
	language = code
	_save()
	language_changed.emit(language)


func toggle_language() -> void:
	set_language("en" if language == "zh" else "zh")


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_save()
	_apply_display()


func toggle_fullscreen() -> void:
	set_fullscreen(not fullscreen)


func set_quality(mode: int) -> void:
	quality = clampi(mode, 0, 2)
	_save()
	quality_changed.emit(quality)


func cycle_quality() -> void:
	set_quality((quality + 1) % 3)


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_save()
	if AudioManager != null and AudioManager.has_method("set_sfx_volume"):
		AudioManager.set_sfx_volume(sfx_volume)


func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_save()
	if MusicManager != null and MusicManager.has_method("set_music_volume"):
		MusicManager.set_music_volume(music_volume)


func _apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_WINDOWED
	if fullscreen:
		mode = DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(mode)


func t(id: String, args: Array = []) -> String:
	var entry = STRINGS.get(id)
	if entry == null:
		return id
	var text: String = entry.get(language, entry.get("en", id))
	if not args.is_empty():
		text = text.format(args)
	return text


func state_name(state: String) -> String:
	var id := "state." + state
	return t(id) if STRINGS.has(id) else state


func grade_title(grade: String) -> String:
	var id := "grade." + grade
	return t(id) if STRINGS.has(id) else t("grade.D")


func hazard(text: String) -> String:
	var id: String = HAZARD_IDS.get(text, "")
	return t(id) if id != "" else text


# ---- 持久化 ----

func _load() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		language = DEFAULT_LANGUAGE
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	# 用 JSON.new().parse() 而不是 JSON.parse_string()：设置文件被写坏时
	# parse_string 会往控制台打一条引擎 ERROR，玩家侧看起来像崩溃；
	# 这里静默退回默认语言即可。
	var json := JSON.new()
	var text := file.get_as_text()
	file.close()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return
	var parsed: Dictionary = json.data
	var code: String = str(parsed.get("language", DEFAULT_LANGUAGE))
	if code in LANGUAGES:
		language = code
	fullscreen = bool(parsed.get("fullscreen", false))
	quality = clampi(int(parsed.get("quality", 0)), 0, 2)
	sfx_volume = clampf(float(parsed.get("sfx_volume", 0.65)), 0.0, 1.0)
	music_volume = clampf(float(parsed.get("music_volume", 0.65)), 0.0, 1.0)


func _save() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"language": language, "fullscreen": fullscreen, "quality": quality,
		"sfx_volume": sfx_volume, "music_volume": music_volume}))
	file.close()


func settings_path_absolute() -> String:
	return ProjectSettings.globalize_path(SETTINGS_PATH)


# ---- 文本表 ----

const HAZARD_IDS := {
	"LOW ROCK": "hazard.low_rock",
	"LOW BEAM": "hazard.low_beam",
	"LOW BIRD": "hazard.low_bird",
	"DOCK BEAM": "hazard.dock_beam",
	"SHARK": "hazard.shark",
	"REEF ARCH": "hazard.dive_gate",
	"FLOATING LOG": "hazard.floating_log",
	"TURTLE LEAP": "action.leap",
	"TURTLE DIVE": "action.dive",
	"JUMP + DIVE": "action.jump_and_dive",
	"REEF": "hazard.reef",
	"REEF CHAIN": "hazard.reef_chain",
	"LONG WALL": "hazard.long_wall",
	"SINK GATE": "hazard.sink_gate",
	"FINAL GATE": "hazard.final_gate",
	"LOW BAR": "hazard.low_bar",
	"ROCK + BEAM": "hazard.rock_beam",
	"JUMP OVER": "action.jump_or_dive",
	"CROUCH DOWN": "action.crouch_or_dive",
	"STAY HIGH": "action.stay_high",
	"HAND OVER TO SINK": "action.dive_through",
	"TAKE THE RABBIT": "action.take_rabbit",
	"DON'T JUMP": "action.dont_jump",
	"JUMP THEN CROUCH": "action.jump_then_crouch",
	"CROUCH AFTER LANDING": "action.crouch_after_landing",
	"JUMP THE ROCK - THE RABBIT JUMPS": "lesson.rock",
	"CROUCH UNDER THE BEAM - THE RABBIT DUCKS": "lesson.beam",
	"REEFS SIT DEEP - STAY ON THE SURFACE": "lesson.reef",
	"LONG WALL - HAND OVER AND THE SHELL SINKS": "lesson.wall",
	"SINK GATE - THE SHELL SINKS WHILE THE RABBIT IS IN CHARGE": "lesson.sink_gate",
	"LOW BAR - KEEP THE RABBIT ON THE SHELL": "lesson.airbar",
	"THREE CLEAN PASSES TRIGGER SHOWTIME": "lesson.combo",
}

const STRINGS := {
	# ---- 主菜单 ----
	"menu.title": {"zh": "TURBBIT BRO!", "en": "TURBBIT BRO!"},
	"menu.subtitle": {
		"zh": "我的兄弟去哪了？！",
		"en": "WHERE'S MY BROTHER?!"},
	"menu.tagline": {
		"zh": "一个脑子，两具身体，还有一个暴躁的龟壳。",
		"en": "ONE MIND. TWO BODIES. ONE VERY GRUMPY SHELL."},
	"menu.best": {
		"zh": "最佳 {0} 秒   连击 {1}",
		"en": "BEST {0} s   STREAK {1}"},
	"menu.no_record": {"zh": "还没有纪录", "en": "NO RECORD YET"},
	# ---- 开场占位（Phase V P2-7）----
	"opening.hint": {
		"zh": "↑ 跳跃    ↓ 趴低",
		"en": "↑ JUMP    ↓ CROUCH"},
	# CORE-FEEL-07 P1-C：第一次讲食物放在开场画面（没有任何障碍，不是高压链中间）。
	# 已经跳过开场的人，在食物接近时还会看到 HUD 的持续预告。
	"opening.food": {
		"zh": "海藻：加速 / 跳更高",
		"en": "SEAWEED: SPEED / HIGHER JUMP"},
	"opening.skip": {"zh": "任意键跳过", "en": "PRESS ANY KEY TO SKIP"},
	"menu.start": {"zh": "回车  -  开始追逐", "en": "ENTER  -  START CHASE"},
	"menu.settings": {"zh": "设置", "en": "SETTINGS"},
	"menu.story": {"zh": "剧情回顾", "en": "STORY"},
	"menu.credits": {"zh": "制作人员名单", "en": "CREDITS"},
	"menu.quit": {"zh": "退出", "en": "QUIT"},
	"credits.title": {"zh": "制作人员名单", "en": "CREDITS"},
	"credits.skip": {"zh": "任意键返回", "en": "PRESS ANY KEY"},
	"credits.thanks": {"zh": "感谢您的游玩！", "en": "THANKS FOR PLAYING!"},
	"credits.stats_header": {"zh": "—— 战 损 报 告 ——", "en": "DAMAGE REPORT"},
	"credits.stats_ouch": {"zh": "哎哟喂 {0} 次", "en": "OW! x{0}"},
	"credits.stats_water": {"zh": "喝了 {0} 口海水", "en": "DRANK SEAWATER x{0}"},
	"credits.stats_oxygen": {"zh": "差点变成鱼 {0} 次", "en": "ALMOST A FISH x{0}"},
	"credits.stats_best": {"zh": "历史最高 {0}", "en": "BEST {0}"},
	"credits.stats_max": {"zh": "满分 {0}　还差 {1}",
		"en": "MAX {0} · {1} TO GO"},
	"credits.role.music": {"zh": "音乐", "en": "MUSIC"},
	"credits.role.obstacle": {"zh": "障碍设计", "en": "LEVEL & OBSTACLE DESIGN"},
	"credits.role.visual": {"zh": "视觉与 UI", "en": "VISUAL & UI"},
	"credits.role.character": {"zh": "角色与背景", "en": "CHARACTER & BACKGROUND"},
	"credits.role.lead": {"zh": "制作人", "en": "PRODUCER"},
	"menu.language": {"zh": "语言：简体中文", "en": "LANGUAGE: ENGLISH"},
	# 2026-11-11 补充指令：主菜单必须是可点的按钮，不再只靠快捷键。
	"menu.start_game": {"zh": "开始追逐", "en": "START THE CHASE"},
	# 2026-11-21 主菜单专项：中央场景 + 中央偏下纯文字菜单。
	"menu.recover_bro": {"zh": "找回我的兄弟", "en": "FIND MY BRO"},
	"menu.tune_state": {"zh": "调整状态", "en": "TUNE UP"},
	"menu.leave_it": {"zh": "就这样吧", "en": "LEAVE IT"},
	"menu.producer": {"zh": "制作人测试", "en": "PRODUCER TESTS"},
	"menu.settings_button": {"zh": "设置", "en": "SETTINGS"},
	"menu.test_arena": {"zh": "动态障碍测试场", "en": "TEST ARENA"},
	"arena.title": {"zh": "动态障碍测试场", "en": "TEST ARENA"},
	"arena.type": {"zh": "障碍类型", "en": "OBSTACLE"},
	"arena.spawn": {"zh": "生成", "en": "SPAWN"},
	"arena.clear": {"zh": "清除", "en": "CLEAR"},
	"arena.restart": {"zh": "重新开始", "en": "RESTART"},
	"arena.stands": {"zh": "看台行为", "en": "STANDS"},
	"arena.intervene": {"zh": "赛道介入", "en": "INTERVENE"},
	"arena.menu": {"zh": "返回主菜单", "en": "MAIN MENU"},
	"arena.hint": {"zh": "鼠标点击面板；障碍生成在龟兔前方 700 px。", "en": "MOUSE ONLY. SPAWNS 700 PX AHEAD."},
	"menu.quit_button": {"zh": "退出游戏", "en": "QUIT"},
	"menu.keys": {
		"zh": "↑↓ 选择   Enter 确认",
		"en": "↑↓ SELECT   ENTER CONFIRM"},
	# FEEL-11：开场连环画 / 教学。
	"comic.skip": {"zh": "K 跳过全部", "en": "K SKIP ALL"},
	"comic.skip_next": {
		"zh": "K 跳过全部   ·   任意键继续",
		"en": "K SKIP   ·   ANY KEY CONTINUE"},
	"comic.1.narr": {
		"zh": "那场龟兔赛跑之后，他们成了最好的朋友。",
		"en": "AFTER THAT FAMOUS RACE, THEY BECAME THE BEST OF FRIENDS."},
	"comic.1.b": {
		"zh": "这天，两人决定去海边放松一下。",
		"en": "TODAY, THE TWO DECIDED TO RELAX AT THE BEACH."},
	"comic.2.narr": {
		"zh": "阳光正好。乌龟啃着西瓜，兔子躺着晒太阳，假期就该这样。
远处的天上，一位魔法师踩着飞毯飞过——看样子还在炼药。
两人见怪不怪：魔法师嘛，总是神神秘秘的。",
		"en": "PERFECT SUNSHINE. BITT MUNCHED WATERMELON WHILE TUBO SOAKED UP THE SUN.
FAR AWAY, A WIZARD GLIDED PAST ON A FLYING CARPET, BREWING SOMETHING.
THEY DIDN'T BLINK. WIZARDS ARE ALWAYS MYSTERIOUS."},
	"comic.3.narr": {
		"zh": "可就在魔法师飞过头顶时——",
		"en": "BUT AS THE WIZARD PASSED OVERHEAD -"},
	"comic.3.hit": {
		"zh": "有个东西掉下来了？！",
		"en": "SOMETHING'S FALLING?!"},
	"tutorial.title": {"zh": "龟壳", "en": "SHELL"},
	"tutorial.step1": {"zh": "喂，注意前面呀。", "en": "HEY - WATCH THE FRONT!"},
	"tutorial.step1_hint": {"zh": "↑ 跳 / ↓ 趴低", "en": "↑ JUMP / ↓ CROUCH"},
	"tutorial.step1_hint_on_turtle": {"zh": "SHIFT可以换我来！", "en": "SHIFT - LET ME TAKE OVER!"},
	"tutorial.step2": {"zh": "他好像给我们施加了魔法。", "en": "HE PUT A SPELL ON US."},
	"tutorial.step2_hint": {"zh": "SHIFT → ↑ 跃 / ↓ 潜", "en": "SHIFT → ↑ LEAP / ↓ DIVE"},
		"tutorial.step3": {"zh": "浮木一上一下：你先跳，再换我潜过去！", "en": "OVER THE TOP, UNDER THE BOTTOM - JUMP, THEN DIVE!"},
	"tutorial.step3_hint": {"zh": "↑ 跳 → SHIFT → ↓ 潜", "en": "↑ JUMP → SHIFT → ↓ DIVE"},
		"tutorial.step4_q": {"zh": "失控会怎样？", "en": "WHAT HAPPENS IF WE LOSE IT?"},
	"tutorial.step4_a": {"zh": "好像会让我们掉水里！", "en": "I THINK WE FALL IN!"},
		"intro.skip": {"zh": "K 跳过全部", "en": "K SKIP ALL"},
	"intro.dock_1": {"zh": "啊，我咋变成龟壳了？！", "en": "WAIT — I'M A SHELL?!"},
	"intro.dock_2": {"zh": "啊，我的龟壳去哪了？好奇怪呀！", "en": "HEY — WHERE'D MY SHELL GO? THAT'S WEIRD!"},
	"intro.dock_both": {
		"zh": "你变成龟壳了？！　你变成我了？！",
		"en": "YOU'RE A SHELL?!  YOU'RE ME?!"},
	"intro.dock_shift": {
		"zh": "等等……我好像还能换到你那边去？",
		"en": "WAIT... I THINK I CAN SWAP INTO YOU?"},
	"intro.dock_go": {
		"zh": "我可不想变成这样，应该是那个魔法师干的好事。",
		"en": "I DON'T WANT TO BE LIKE THIS — THAT MAGICIAN DID IT."},
	"intro.dock_chase": {
		"zh": "我想我的壳了，我们快去追上他！",
		"en": "I MISS MY SHELL — LET'S GO CATCH HIM!"},
		"tutorial.done": {"zh": "我们好像得小心前面的障碍了！", "en": "WE'D BETTER WATCH OUT FOR THE OBSTACLES AHEAD!"},
	"tutorial.skip": {"zh": "K 跳过全部", "en": "K SKIP ALL"},
	"tutorial.fail": {"zh": "哎呀，别急，再来一次。", "en": "OOPS - TAKE IT EASY, TRY AGAIN."},
	"quit.title": {"zh": "要退出游戏吗？", "en": "QUIT GAME?"},
	"quit.body": {
		"zh": "还没冲线，退出后本局进度不会保留。",
		"en": "The run is not finished. Progress will be lost."},
	"quit.yes": {"zh": "退出", "en": "QUIT"},
	"quit.no": {"zh": "取消", "en": "CANCEL"},
	# 只留开局必须知道的按键。F3 是调试层，不占玩家文本。
	"menu.hint": {
		"zh": "SHIFT 换人    ↑ 跳 / 跃起    ↓ 趴低 / 下潜",
		"en": "SHIFT SWAP   ↑ JUMP / LEAP   ↓ CROUCH / DIVE"},

	# ---- 设置 ----
	"settings.title": {"zh": "设置", "en": "SETTINGS"},
	"settings.language": {
		"zh": "语言    L - 切换（当前：简体中文）",
		"en": "LANGUAGE    L - SWITCH (CURRENT: ENGLISH)"},
	"settings.back": {"zh": "ESC / S  -  返回", "en": "ESC / S  -  BACK"},
	"settings.back_button": {"zh": "返回", "en": "BACK"},
	"settings.fullscreen_on": {"zh": "全屏：开", "en": "FULLSCREEN: ON"},
	# 2026-11-27（制作人）：画质开关放在「显示」这一栏，和全屏同一行。
	"settings.quality_auto": {"zh": "画质：自动", "en": "QUALITY: AUTO"},
	"settings.quality_high": {"zh": "画质：高", "en": "QUALITY: HIGH"},
	"settings.quality_low": {"zh": "画质：低", "en": "QUALITY: LOW"},
	"settings.fullscreen_off": {"zh": "全屏：关", "en": "FULLSCREEN: OFF"},
	"settings.keys": {
		"zh": "↑↓ 选择   Enter 确认   L 切换语言",
		"en": "↑↓ SELECT   ENTER CONFIRM   L SWITCH LANGUAGE"},
	"settings.note": {
		"zh": "语言只换文字，不改玩法，也不影响比赛纪录。",
		"en": "Language only changes text. It does not affect gameplay or records."},
	# ---- HUD ----
	"who.rabbit": {"zh": "兔子", "en": "TUBO"},
	"who.turtle": {"zh": "乌龟", "en": "BITT"},
	"hud.speed": {"zh": "速度    {0}", "en": "SPEED   {0}"},
	"hud.cruise": {"zh": "巡航", "en": "CRUISE"},
	"hud.boost": {"zh": "加速", "en": "BOOST"},
	"hud.turbo": {"zh": "加速！", "en": "TURBO!"},
	"hud.rabbit_boost": {
		"zh": "跳得更高",
		"en": "HIGHER JUMP"},
	# CORE-FEEL-07 P1-C：接近食物时 HUD 同时预告两种效果，并明确“现在谁吃”。
	# {0} 是当前操控者的角色名（兔子 / 乌龟）。
	"hud.snack_ahead": {
		"zh": "{0} 吃",
		"en": "{0} EATS"},
	"hud.snack_cant": {
		"zh": "够不到",
		"en": "OUT OF REACH"},
	"hud.snack_preview": {
		"zh": "兔子 ↑ / 乌龟 »",
		"en": "TUBO ↑ / BITT »"},
	"hud.zone_num": {"zh": "区域 {0}/3", "en": "ZONE {0}/3"},
	"hud.zone_1": {"zh": "海岸", "en": "COAST"},
	"hud.zone_2": {"zh": "水道", "en": "CANAL"},
	"hud.zone_3": {"zh": "码头", "en": "DOCKS"},
	"hud.chase_remaining": {"zh": "码头", "en": "DOCKS"},
	"hud.chase_caught": {"zh": "码头", "en": "DOCKS"},
	"hud.progress": {
		"zh": "赛程 {0}/{1}",
		"en": "RACE {0}/{1}"},
	"hud.surface": {"zh": "回气", "en": "BREATHING"},
	"hud.emergency": {"zh": "回气", "en": "BREATHING"},
	"hud.airborne": {"zh": "空中", "en": "AIRBORNE"},
	"hud.rescuing": {"zh": "救援中 {0}s", "en": "RESCUE {0}s"},
	"hud.rescuing_air": {"zh": "救援中 {0}s", "en": "RESCUE {0}s"},
	"hud.rescue_return": {"zh": "救援中 {0}s", "en": "RESCUE {0}s"},
	"hud.underwater": {"zh": "水下", "en": "UNDERWATER"},
	# 阶段 4 紧凑 HUD：控制权 + 各自状态 + 只在硬直/滑移时出现的晃动条。
	# Phase G：daze 已封顶且不再判事故，所以这里量的是“现在晃得多厉害”，
	# 不是“离掉下去还有多远”——旧文案“倾覆风险”会承诺一个不存在的结果。
	"hud.control": {"zh": "操控", "en": "CONTROL"},
	"hud.stamina": {"zh": "力气 {0}", "en": "STRENGTH {0}"},
	"hud.unstable": {"zh": "失控", "en": "UNSTABLE"},
	"hud.oxygen_short": {"zh": "氧气", "en": "AIR"},
	"hud.stamina_short": {"zh": "体力", "en": "STAMINA"},
	"hud.stamina_release": {"zh": "松开 ↓ 恢复体力", "en": "RELEASE ↓ TO RECOVER"},
	"hud.stamina_recover": {"zh": "体力恢复中", "en": "RECOVERING"},

	"hud.control_now": {"zh": "SHIFT 换人", "en": "SHIFT TO SWAP"},
	"hud.acting": {"zh": "{0}", "en": "{0}"},
	"hud.standby_stable": {"zh": "待命", "en": "STANDBY"},
	"hud.standby_risk": {"zh": "待命 · 在晃", "en": "STANDBY · WOBBLY"},
	# 神游一旦开始就不再加“待命”前缀：行本身就在角色名下，前缀只是占宽度；
	# 省下来的位置留给后面的“具体后果”。
	# CORE-FEEL-07 P1-D：只写“它现在在想别的”不够——用户试玩时看不出神游满值
	# 到底会怎样。状态行后面直接跟这一刻真正生效的代价（读控制器当前值）。
	"hud.drift_effect_rabbit": {
		"zh": "{0}%",
		"en": "{0}%"},
	"hud.drift_effect_rabbit_light": {
		"zh": "{0}%",
		"en": "{0}%"},
	"hud.drift_effect_turtle": {
		"zh": "{0}%",
		"en": "{0}%"},
	"hud.drift_effect_turtle_light": {
		"zh": "{0}%",
		"en": "{0}%"},
	# 受控恢复中只报主代价（百分比），并把“回神中”放在数字前：恢复的核心读数
	# 是“数字在变好”，同时英文面板也塞得下（满值 + 两行状态时面积仍 <= 8%）。
	"hud.drift_recover_rabbit": {
		"zh": "{0}%",
		"en": "{0}%"},
	"hud.drift_recover_turtle": {
		"zh": "{0}%",
		"en": "{0}%"},
	"hud.rabbit_risk": {"zh": "在晃 {0}%", "en": "WOBBLE {0}%"},
	"hud.turtle_risk": {"zh": "在晃 {0}%", "en": "WOBBLE {0}%"},
	# REBUILD-05 C2：协作时机提示。只在障碍进入 520 px 预警圈时出现，
	# 有效窗口用“现在”，窗口过去用“已错过”明确结束。
	"hud.coop_prepare": {"zh": "{0}  准备", "en": "{0}  GET READY"},
	"hud.coop_now": {"zh": "{0}，就现在！", "en": "{0}  NOW!"},
	"hud.coop_missed": {"zh": "{0}  已错过", "en": "{0}  MISSED"},
	"hud.coop_tag": {"zh": "可 {0}", "en": "{0} READY"},
	"hud.coop_assist": {"zh": "配合", "en": "ASSIST"},
	# REBUILD-05 G2：BRO DIVE 的第二步——“该松手了”。B3 实测：一直按住 ↓
	# 会把壳停在水下 150 px，兔子落壳时擦水白记一次事故，而画面上只有水花差别。
	# 这条提示只在“兔子还在空中 + 壳还在浮木右侧下潜”时出现，松手就消失。
	"hud.coop_release": {"zh": "去接兔子", "en": "RELEASE ↓ - SURFACE & CATCH!"},
	"feedback.waterlogged": {"zh": "呛水了", "en": "SPLUTTER"},
	# 兄弟情和干净通过合并成一个三格计数。
	"hud.bond": {"zh": "兄弟配合 {0}/{1}", "en": "BRO COMBO {0}/{1}"},
	# §七-9：hud.score 已移除——固定数字总分不再出现在玩家界面。
	# 旧 MISCHIEF 过载槽（hud.bro_meter / bro_other / bro_meter_role）
	# 已无任何代码引用，2026-11-18 删除。

	# ---- 角色与氧气状态 ----
	"state.RIDING": {"zh": "骑乘", "en": "RIDING"},
	"state.RECOVERING": {"zh": "恢复中", "en": "RECOVERING"},
	"state.RELAXED": {"zh": "有点发飘", "en": "DRIFTING"},
	"state.NO_POWER": {"zh": "无动力", "en": "NO POWER"},
	"state.TOO_DEEP": {"zh": "过深", "en": "TOO DEEP"},
	"state.SLIDING": {"zh": "正在滑落", "en": "SLIPPING"},
	"state.EDGE": {"zh": "快掉了", "en": "ABOUT TO FALL"},
	"state.STUNNED": {"zh": "眩晕", "en": "STUNNED"},
	"state.SHOWTIME": {"zh": "表演中", "en": "SHOWTIME"},
	"state.AIRBORNE": {"zh": "空中", "en": "AIRBORNE"},
	"state.WAITING_CATCH": {"zh": "落水 · 等接应", "en": "IN WATER · WAIT"},
	"state.CRUISING": {"zh": "巡航", "en": "CRUISING"},
	"state.BOOSTING": {"zh": "加速", "en": "BOOSTING"},
	"state.SURFACING": {"zh": "上浮", "en": "SURFACING"},
	"state.DIVING": {"zh": "下潜", "en": "DIVING"},
	"state.CROUCHING": {"zh": "趴低", "en": "CROUCHING"},
	"state.GRIPPING": {"zh": "抓紧", "en": "GRIPPING"},
	"state.LEAPING": {"zh": "跃起", "en": "LEAPING"},
	"state.DUNKED": {"zh": "被浪压进水里", "en": "DUNKED"},
	# CORE-FEEL-07C：撞上障碍时壳是真的翻过去了，状态字必须和第 0.9 s 的画面一致，
	# 不能整段都说“被浪压进水里”。
	"state.BELLY_UP": {"zh": "翻肚皮", "en": "BELLY UP"},
	"state.UNSTEADY": {"zh": "轻微晃动", "en": "UNSTEADY"},
	"state.WOBBLING": {"zh": "明显摇晃", "en": "WOBBLING"},
	"state.FLIP_RISK": {"zh": "要翻了", "en": "FLIP RISK"},
	"state.DAZED": {"zh": "恍惚", "en": "DAZED"},
	"state.SINKING": {"zh": "下沉", "en": "SINKING"},
	"state.DEEP": {"zh": "过深", "en": "DEEP"},
	"state.DANGER": {"zh": "危险", "en": "DANGER"},
	"state.UNCONSCIOUS": {"zh": "昏迷", "en": "UNCONSCIOUS"},
	"state.EMERGENCY": {"zh": "紧急", "en": "EMERGENCY"},
	"state.JUMPING": {"zh": "跳跃", "en": "JUMPING"},
	"state.FALLING": {"zh": "下落", "en": "FALLING"},
	"state.RESCUING": {"zh": "救援", "en": "RESCUING"},
	"state.SAFE": {"zh": "安全", "en": "SAFE"},
	"state.LOW": {"zh": "偏低", "en": "LOW"},
	"state.CRITICAL": {"zh": "告急", "en": "CRITICAL"},
	"state.EMPTY": {"zh": "耗尽", "en": "EMPTY"},

	# ---- 事故 ----
	"accident.RABBIT_SLIP": {"zh": "滑落", "en": "SLIP"},
	"accident.RABBIT_WATER": {"zh": "落水", "en": "IN WATER"},
	"accident.RABBIT_AIR": {"zh": "被抛到空中", "en": "IN THE AIR"},
	"accident.OXYGEN_OUT": {"zh": "氧气耗尽", "en": "OXYGEN OUT"},
	"accident.TURTLE_REEF": {"zh": "撞礁 / 下沉", "en": "REEF / SINK"},
	"accident.RABBIT_STUN": {"zh": "硬直", "en": "STUN"},

	# ---- 等级 ----
	"grade.S": {"zh": "干得漂亮！追上他了", "en": "NICE ONE! WE GOT HIM"},
	"grade.A": {"zh": "海上冲浪挺有趣", "en": "SURFING'S PRETTY FUN, HUH?"},
	"grade.B": {"zh": "看来还得加把劲", "en": "GOTTA PUSH HARDER"},
	"grade.C": {"zh": "这不是我们的实力吧？", "en": "THAT WASN'T US, WAS IT?"},
	"grade.D": {"zh": "兄弟一去不复返，徒留暴躁小龟壳", "en": "MY BRO'S GONE. ALL I'VE GOT LEFT IS THIS GRUMPY LITTLE SHELL."},

	# ---- 区域 ----
	# ---- 障碍提示 ----
	"hazard.low_rock": {"zh": "水面障碍", "en": "LOW ROCK"},
	"hazard.low_beam": {"zh": "低梁", "en": "LOW BEAM"},
	"hazard.low_bird": {"zh": "海鸥", "en": "LOW BIRD"},
	"hazard.dock_beam": {"zh": "码头横梁", "en": "DOCK BEAM"},
	"hazard.shark": {"zh": "鲨鱼", "en": "SHARK"},
	"hazard.dive_gate": {"zh": "水下拱门", "en": "REEF ARCH"},
	"hazard.floating_log": {"zh": "浮木", "en": "FLOATING LOG"},
	"hazard.high_wall": {"zh": "", "en": ""},
	"hazard.reef": {"zh": "暗礁", "en": "REEF"},
	"hazard.reef_chain": {"zh": "礁链", "en": "REEF CHAIN"},
	"hazard.long_wall": {"zh": "长墙", "en": "LONG WALL"},
	"hazard.sink_gate": {"zh": "下沉门", "en": "SINK GATE"},
	"hazard.final_gate": {"zh": "终点门", "en": "FINAL GATE"},
	"hazard.low_bar": {"zh": "低杆", "en": "LOW BAR"},
	"hazard.rock_beam": {"zh": "礁石 + 横梁", "en": "ROCK + BEAM"},
	"action.jump_or_dive": {"zh": "跳过去", "en": "JUMP OVER"},
	"action.crouch_or_dive": {"zh": "趴下", "en": "CROUCH DOWN"},
	"action.leap": {"zh": "↑ 跃起", "en": "↑ LEAP"},
	"action.dive": {"zh": "↓ 下潜", "en": "↓ DIVE"},
	"action.jump_and_dive": {"zh": "跳 + 潜", "en": "JUMP + DIVE"},
	"action.stay_high": {"zh": "保持水面", "en": "STAY HIGH"},
	"action.dive_through": {"zh": "换人让壳沉", "en": "HAND OVER TO SINK"},
	"action.take_rabbit": {"zh": "换人", "en": "SWAP"},
	"action.dont_jump": {"zh": "别跳", "en": "DON'T JUMP"},
	"action.jump_then_crouch": {"zh": "先跳再趴", "en": "JUMP THEN CROUCH"},
	"action.crouch_after_landing": {"zh": "落地后趴下", "en": "CROUCH AFTER LANDING"},
	# REBUILD-05 G19：教学文本以前只说“兔子按 ↓”，没说怎么变成兔子。
	# 新手在乌龟身上按 ↓ 会下潜（另一个动作），然后莫名其妙撞梁。
	# 需要换人的类型，第一次教学就把 SHIFT 点名出来。
	"lesson.rock": {
		"zh": "兔子 SHIFT → ↑ 跳",
		"en": "TUBO SHIFT → ↑ JUMP"},
	"lesson.beam": {
		"zh": "兔子 SHIFT → ↓ 趴低",
		"en": "TUBO SHIFT → ↓ CROUCH"},
	"lesson.reef": {
		"zh": "水下拱门：贴着水面走，别沉下去。",
		"en": "STAY ON THE SURFACE"},
	"lesson.wall": {
		"zh": "SHIFT → 壳会沉",
		"en": "SHIFT → SHELL SINKS"},
	"lesson.sink_gate": {
		"zh": "兔子 掌舵时壳会沉",
		"en": "TUBO STEERS, SHELL SINKS"},
	"lesson.airbar": {
		"zh": "低横梁：兔子别离开壳。",
		"en": "KEEP TUBO ON THE SHELL"},
	"lesson.combo": {
		"zh": "三次干净通过，触发合拍。",
		"en": "CLEAN PASSES. DON'T CRASH."},
	"lesson.bird": {
		"zh": "兔子 ↓ 趴低",
		"en": "TUBO ↓ CROUCH"},
	"lesson.dock_beam": {
		"zh": "兔子 ↓ 趴低",
		"en": "TUBO ↓ CROUCH"},
	"lesson.gate": {
		"zh": "乌龟 ↓ 潜",
		"en": "BITT ↓ DIVE"},
	"lesson.shark": {
		"zh": "乌龟 ↑ 跃",
		"en": "BITT ↑ LEAP"},
	# REBUILD-05 G2：第三步以前没有说法——越过木尾要松手，否则壳停在水下、
	# 兔子落壳擦水。教学只加这一句，和 HUD 的“松开 ↓”提示用同一套说法。
	"lesson.log": {
		"zh": "兔子 ↑ → SHIFT → 乌龟 ↓",
		"en": "TUBO ↑ → SHIFT → BITT ↓"},

	# REBUILD-05 G19：A 类障碍（低梁/海鸟/岩檐）只在兔子的那一层判定。
	# 玩家当时要是在操控乌龟，兔子只是“搭车”，根本没法躲——但画面上看起来
	# 就是“我什么都没按就撞了”。第一次发生时给一句换人，一局只说一次。
	"hint.take_rabbit": {
		"zh": "龟壳：切过去，只有他能躲。",
		"en": "SHELL: SWAP - ONLY HE CAN DODGE."},

	# ---- 场景文字与提示 ----
	"world.danger_depth": {"zh": "危险深度", "en": "DANGER DEPTH"},
	"world.finish": {"zh": "终点", "en": "FINISH"},
	"world.safe_above": {"zh": "跳上面", "en": "JUMP ABOVE"},
	"world.safe_below": {"zh": "潜下面", "en": "DIVE BELOW"},
	"world.current": {"zh": "急流", "en": "CURRENT"},
	"world.dive_here": {"zh": "潜下去", "en": "DIVE"},
	"world.ollie": {"zh": "跃墙", "en": "OLLIE"},
	"world.jump_here": {"zh": "跳过去", "en": "JUMP"},
	"world.blocked": {"zh": "过不去", "en": "BLOCKED"},
	"world.winch_up": {"zh": "网升起 ↑", "en": "NET UP ↑"},
	"world.net_low": {"zh": "网压低了", "en": "NET LOW"},
	"world.showtime_pop": {"zh": "", "en": ""},
	"combo.bro_dive": {"zh": "兄弟下潜", "en": "BRO DIVE"},
	"combo.bro_ollie": {"zh": "兄弟蹬墙", "en": "BRO OLLIE"},
	"world.paused": {"zh": "已暂停", "en": "PAUSED"},
	"pause.title": {"zh": "已暂停", "en": "PAUSED"},
	"pause.breath": {"zh": "喘口气，兄弟。", "en": "Take a breath, bro."},
	"pause.resume": {"zh": "继续游戏", "en": "RESUME"},
	"pause.settings": {"zh": "设置", "en": "SETTINGS"},
	"pause.restart": {"zh": "重新开始", "en": "RESTART"},
	"pause.menu": {"zh": "返回主菜单", "en": "MAIN MENU"},
	"pause.keys": {
		"zh": "ESC 继续   R 重开   M 主菜单",
		"en": "ESC RESUME   R RESTART   M MENU"},
	# CORE-FEEL-07 P1-C：暂停是玩家唯一能停下来读规则的地方，食物规则写在暂停页。
	"pause.food": {
		"zh": "能量海藻：SHIFT 决定谁吃 — ↑ 跳更高 / » 加速",
		"en": "SNACK: SHIFT PICKS WHO EATS - ↑ HIGHER / » TURBO"},
	# FEEL-09 P1-A：暂停页可重新打开的帮助。按“谁 + 为什么 + 按什么”写，
	# 每条一行，最多两行；不新增美术素材。
	"pause.help": {"zh": "帮助 / 操作说明", "en": "HELP / CONTROLS"},
	"pause.help_title": {"zh": "龟壳的巧思", "en": "THE SHELL'S GUIDE"},
	"pause.help_page_1": {
		"zh": "用SHIFT来切换意识，但是要注意保持失控条，否则？",
		"en": "PRESS SHIFT TO SWAP BODIES. WHOEVER YOU'RE IN DOES WHAT YOU SAY: I SWIM FORWARD, YOU HANDLE ↑ LEAP / ↓ DIVE. HIS SIDE: ↑ JUMP / ↓ CROUCH."},
	"pause.help_page_2": {
		"zh": "不同的障碍躲避的方式不一样，我们可要好好配合",
		"en": "BEAMS, GULLS, ROCKS: ↑ JUMP / ↓ CROUCH. ARCHES, SHARKS: ↓ DIVE / ↑ LEAP. LOGS AND WALLS: BOTH."},
	"pause.help_page_3": {
		"zh": "水下会消耗氧气，注意消耗",
		"en": "AIR DRAINS UNDERWATER - WATCH IT."},
	"pause.help_page_4": {
		"zh": "下潜的深度是有限的，再深也没办法了。",
		"en": "I CAN ONLY DIVE SO DEEP - ANY DEEPER AND I JUST CAN'T."},
	"pause.help_page_5": {
		"zh": "海藻会让我们跳的更高跑的更快，挺好吃的",
		"en": "KELP MAKES US JUMP HIGHER AND SWIM FASTER. TASTY, TOO."},
	"pause.help_page_6": {
		"zh": "顺利越过障碍会增加我俩的默契，让我们能更快追上那个家伙",
		"en": "CLEAN PASSES AND PRECISE MOVES BUILD OUR SYNC - FILL IT UP AND WE SOMETIMES HIT SHOWTIME."},
	"pause.help_page_7": {
		"zh": "落水按SPACE就可以去接兄弟了",
		"en": "IF I FALL IN, PRESS SPACE TO COME GET ME."},
	"world.pause_hint": {
		"zh": "ESC 继续   SHIFT 换人   R 重开   M 主菜单",
		"en": "ESC RESUME   SHIFT TRANSFER   R RESTART   M MENU"},
	"world.boost": {"zh": "加速带", "en": "BOOST"},
	"world.snack": {"zh": "海藻", "en": "SNACK"},
	"world.eat_now": {"zh": "吃", "en": "EAT"},
	"world.grip": {"zh": "{0}   抓地 {1}%", "en": "{0}  GRIP {1}%"},
	"center.showtime": {"zh": "合拍！", "en": "SHOWTIME!"},
	"center.brotherhood": {"zh": "兄弟情！", "en": "BROTHERHOOD!"},
	"center.shows_over": {"zh": "漂亮，收工！", "en": "NICE - THAT'S A WRAP!"},
	"center.finish": {"zh": "冲线！  {0}  {1}", "en": "FINISH!  {0}  {1}"},
	# CORE-FEEL-07D：满格是“命运绑定 → 两个人一起遭殃”，不是“两个人都有错”。
	# 旧文案“联合惩罚”会让只失误一次的玩家觉得被冤枉，改说后果、不指认谁犯错。
	"center.bro_recover": {
		"zh": "重新出发！",
		"en": "BACK IN ACTION!"},
	"hint.air_low": {"zh": "龟壳：气不多了——切回我这边，我带你上去。", "en": "SHELL: AIR'S LOW - SWAP TO ME AND I'LL GET YOU UP."},
	"hint.air_critical": {"zh": "龟壳：快没气了——切回我这边，马上上来！", "en": "SHELL: ALMOST OUT OF AIR - SWAP TO ME AND SURFACE NOW!"},
	"hint.clean_pass": {"zh": "干净通过  {0}/{1}", "en": "CLEAN PASS  {0}/{1}"},
	"hint.pickup": {"zh": "接住了！", "en": "PICKUP!"},
	"hint.first_bro_dive": {
		"zh": "龟壳：兄弟下潜——先跳，再切到我这边按住 ↓。",
		"en": "SHELL: BRO DIVE - JUMP, THEN SWAP TO ME AND HOLD ↓."},
	"hint.boost": {
		"zh": "龟壳：加速带——你控我的时候，我会自己加速。",
		"en": "SHELL: BOOST LANE - I SPEED UP WHEN YOU'RE DRIVING ME."},
	"hint.snack": {
		"zh": "龟壳：海藻——SHIFT 决定谁吃。",
		"en": "SHELL: SEAWEED - SHIFT PICKS WHO EATS."},
	"hint.wave_hit": {
		"zh": "龟壳：壳翻了——稳住，我自己翻回来。",
		"en": "SHELL: FLIPPED - STEADY, I'LL ROLL BACK."},
	"hint.buoy_hit": {
		"zh": "龟壳：浮标会晃——踩低点再跳。",
		"en": "SHELL: THE BUOY SWAYS - HIT THE LOW POINT, THEN JUMP."},
	# CORE-FEEL-07C：乌龟的失败提示要说“这个障碍该做什么”，不再一律喊换人。
	"hint.shark_hit": {
		"zh": "龟壳：老大和瘦鲨咬壳，胖鲨撞兔子。",
		"en": "SHELL: THE BOSS AND THE THIN SHARK BITE ME; THE FAT ONE GOES FOR TUBO."},
	"hint.gate_hit": {
		"zh": "",
		"en": ""},
	"hint.wall_hit": {
		"zh": "",
		"en": ""},

	# ---- 阶段 4：干净通过 / BRO PASS / 首次教学 ----
	"feedback.clean": {"zh": "", "en": ""},
	"feedback.shark_miss": {"zh": "", "en": ""},
	"feedback.bro_dive": {"zh": "接的不错！", "en": "NICE CATCH!"},
	"feedback.bro_ollie": {"zh": "二段跳来了！", "en": "DOUBLE JUMP!"},
	"feedback.bro_combo": {"zh": "好配合！", "en": "BRO COMBO!"},
	"feedback.leap": {"zh": "", "en": ""},
	"feedback.leap_wait": {"zh": "", "en": ""},
	"feedback.turbo": {"zh": "乌龟 加速！", "en": "BITT TURBO! GULP!"},
	# REBUILD-06 P4：兔子吃到海藻的专属反馈（跳跃强化）。
	"feedback.snack_rabbit": {
		"zh": "兔子 跳跃能力提升！",
		"en": "TUBO ATE! HIGHER JUMP!"},
	# PLAYFUL-04 §4：切到乌龟亲手喂到的正向反馈（不切也照样吃，只是没这一下）。
	"feedback.turbo_switch": {
		"zh": "",
		"en": ""},
	# 2026-11-26（制作人）：饭团改成库存制后的两条反馈 + 教学台词。
	# 2026-11-26（制作人）：教学窗口里的按键牌。兔子和乌龟的动作分开写：
	# 兔子是“起跳 / 蹲下”，乌龟是“跃起 / 下潜”，SHIFT 对应“换人”那句台词。
	"teach.jump": {"zh": "按 ↑ 起跳", "en": "PRESS ↑ JUMP"},
	"teach.crouch": {"zh": "按 ↓ 蹲下", "en": "PRESS ↓ CROUCH"},
	"teach.leap": {"zh": "按 ↑ 跃起", "en": "PRESS ↑ LEAP"},
	"teach.dive": {"zh": "按 ↓ 下潜", "en": "PRESS ↓ DIVE"},
	"teach.swap": {"zh": "按 SHIFT 切换", "en": "PRESS SHIFT TO SWAP"},
	# 2026-11-26（制作人）：取消 E 键和库存——吃到立刻生效，谁吃给谁。
	"feedback.rice_jump": {"zh": "", "en": ""},
	"feedback.rice_dive": {"zh": "", "en": ""},
	"bro.rice_turtle": {
		"zh": "我闻到了前面有饭团的香气，肚子正好饿了。",
		"en": "I can smell rice balls ahead. Just in time."},
	"bro.rice_rabbit": {
		"zh": "好像是诶，我也想吃。",
		"en": "Really? I want one too."},
	"feedback.wave_hit": {"zh": "被掀翻了！", "en": "FLIPPED!"},
	"bro.crouch": {"zh": "快趴下！", "en": "GET DOWN!"},
	"bro.down": {"zh": "往下！", "en": "GO DOWN!"},
	"bro.leap": {"zh": "起跳！", "en": "LEAP!"},
	"bro.bonk": {"zh": "快换人！", "en": "STOP HEADBUTTING IT - SWITCH!"},
	"sleep.full_rabbit": {"zh": "兔子：视角被魔法切换了！", "en": "TUBO: THE MAGIC SWAPPED MY VIEW!"},
	"sleep.full_turtle": {"zh": "龟壳：快失控啦！", "en": "SHELL: HEY - I'M SPINNING OUT!"},
	"sleep.grab_ok": {"zh": "抓住了！", "en": "CAUGHT THE SHELL!"},
		"sleep.telegraph_rabbit": {
		"zh": "龟壳：兔子要失控啦！", "en": "SHELL: TUBO'S SIDE IS STARTING TO DRIFT!"},
	"sleep.telegraph_turtle": {
		"zh": "龟壳：我要失控啦！", "en": "SHELL: I'M STARTING TO DRIFT!"},
	"sleep.zap_switch": {"zh": "", "en": ""},
	"sleep.zap_short": {
		"zh": "小心前面，现在帮不了你！", "en": "SHELL: THE LINK SNAPPED - YOU GOT PULLED BACK!"},
	"feedback.turtle_bonk": {
		"zh": "乌龟撞上去了！",
		"en": "BONK! BITT BOUNCED BACK ({0}/{1})"},
	"cousin.bonk_hint": {
		"zh": "龟壳：别硬顶！先换人，再看清楚再按。",
		"en": "SHELL: STOP HEADBUTTING IT - SWITCH, THEN READ IT."},
		# CORE-FEEL-07C：乌龟撞的不一定是浪。鲨鱼、拱岩、高墙各有自己的失败说法，
	# 否则玩家看到的字和刚撞上的东西对不上。
	# PLAYFUL-04：浮木撞壳的两种失败要分得开，否则玩家不知道错在哪一步。
	# REBUILD-05 G3：按住 ↓ 不放导致的擦水（B3 实测）。和 G2 的“松开 ↓”提示同一套说法。
	# REBUILD-05 G6：会动的障碍首次出现时的一区一次提示。
	# CORE-FEEL-08 P1-C：浮木随浪走仍用这条；岩/箱按身份各说各的来历。
	# FEEL-09 P0-A：Z2 的鲨鱼换成水渠鳗鱼，运动提示也要说清水渠里的来历。
	"feedback.log_smash": {"zh": "浮木碎了", "en": "LOG SMASHED"},
	"feedback.rescue_ok": {"zh": "接住了！兄弟！", "en": "CAUGHT, BRO!"},
	"feedback.rescue_reunion": {
		"zh": "兔子回来了！",
		"en": "TUBO IS BACK!"},
	"feedback.rescue_miss": {
		"zh": "没接住……",
		"en": "MISSED..."},
	"feedback.rescue_auto_interrupt": {
		"zh": "",
		"en": ""},
	"feedback.rescue_auto": {
		"zh": "",
		"en": ""},
	"feedback.rescue_auto_fail": {
		"zh": "",
		"en": ""},
	# REFINE-06 P1：换手的“开始收心”和“真的回过神”分开报，
	# 玩家能看出 SHIFT 立刻有用、但恢复需要持续受控。
	"feedback.shift_take": {
		"zh": "换意识——{0} 开始回神",
		"en": "SHIFT - {0} RECOVERING"},
	# FEEL-09 P0-C：0.20 s 锁定期间的轻量反馈（不排队、不补发）。
	"feedback.shift_lock": {
		"zh": "冷却中",
		"en": "NOT YET"},
	# FEEL-11 B3：电流接力。普通换人不给字；只有两边都动了才提示。
	"feedback.relay_clever": {
		"zh": "接力漂亮",
		"en": "NICE RELAY"},
	"feedback.relay_perfect": {
		"zh": "完美接力",
		"en": "PERFECT RELAY"},
	# FEEL-09 P0-D：Showtime 完成奖励（分 + 实际氧气增量），只在正常完成时出现。
	"feedback.showtime_reward": {
		"zh": "漂亮！",
		"en": "NICE! THAT CLICKED. OXYGEN +{0}"},
	"feedback.showtime_reward_full": {
		"zh": "好配合！",
		"en": "GREAT TEAMWORK!"},
	"feedback.od_ready_rabbit": {
		"zh": "",
		"en": ""},
	"feedback.od_ready_turtle": {
		"zh": "",
		"en": ""},
	"feedback.od_spring": {"zh": "兔子 弹簧过载！", "en": "TUBO: SPRING OVERLOAD!"},
	"feedback.od_shell": {"zh": "乌龟 旋壳过载！", "en": "BITT: SHELL OVERDRIVE!"},
	"feedback.guard_block": {"zh": "挡下了！", "en": "BLOCKED!"},
	"feedback.guard_precise": {"zh": "精准反击！+50", "en": "PERFECT COUNTER! +50"},
	"feedback.drift_back": {
		"zh": "{0}回过神了",
		"en": "{0} IS BACK"},
	# CORE-FEEL-07 P1-D：越过 6 s / 9 s 阈值时报警一次，并写出此刻的具体代价。
	# 只报“升级”，不报降级（恢复由 drift_back 负责），快速换手不会连刷。
	"feedback.drift_warn_restless": {
		"zh": "龟壳：{0}这边有点发麻——{1}",
		"en": "SHELL: {0}'S SIDE IS GOING NUMB - {1}"},
	"feedback.drift_warn_mischief": {
		"zh": "龟壳：{0}这边撑不住了——{1}",
		"en": "SHELL: {0}'S SIDE CAN'T HOLD ON - {1}"},
	# CORE-FEEL-08 P0-A：失控时“按了没马上动”要报一次，否则玩家会以为按键坏了。
	# 每个角色 2.5 s 最多一条；只说“慢半拍”，不报具体毫秒。
	"feedback.drift_lag_rabbit": {
		"zh": "",
		"en": ""},
	"feedback.drift_lag_turtle": {
		"zh": "",
		"en": ""},
	# 恶作剧阶段的自主动作：BITT 自己趴下一下（安全方向），不是惩罚，是“没在听指挥”。
	"prompt.jump": {"zh": "↑ 跳跃", "en": "↑ JUMP"},
	"prompt.crouch": {"zh": "↓ 趴低", "en": "↓ CROUCH"},
	"prompt.rescue_simple": {
		"zh": "SHIFT 换到乌龟，潜到他下面",
		"en": "SHIFT to the turtle — dive under him"},
	"prompt.rescue_dive": {
		"zh": "按住 ↓ 潜到他下面",
		"en": "Hold ↓ — dive under him"},
	# REBUILD-05 F：首次教学提示要看“你现在控的是谁”。玩家先按过 SHIFT 再遇到
	# 第一组时，旧文案会让他按错人（比如已控乌龟，还叫他“SHIFT + ↓”）。
	# 兔子专属的障碍：提示先换回兔子；乌龟专属的：去掉多余的 SHIFT。
	# FEEL-09 P0-A：Z2 室内码头的三个新身份。每条都先说“为什么”，再说按键。

	# ---- 大字反馈 ----
	"banner.slip": {"zh": "倒霉，没抓住！", "en": "WIPEOUT!"},
	"banner.water": {"zh": "扑通！落水", "en": "SPLASH!"},
	"banner.stun": {"zh": "", "en": ""},
	"banner.hit": {"zh": "", "en": ""},
	"banner.reef": {"zh": "撞上了！", "en": "HIT THE REEF!"},
	"banner.oxygen": {"zh": "喘不过来气了！快上去！", "en": "NO AIR! EMERGENCY ASCENT"},
	"banner.pickup": {"zh": "", "en": ""},
	"banner.rescue": {"zh": "获救", "en": "RESCUED"},

	# ---- 结算 ----
	"fail.title": {"zh": "我把兄弟弄丢了", "en": "I LOST MY BROTHER"},
	"fail.sub": {
		"zh": "氧气耗尽了。",
		"en": "OUT OF AIR."},
	"fail.reason_oxygen": {"zh": "", "en": ""},
	"fail.sub_bonk": {
		"zh": "连续的撞击使我晕厥。",
		"en": "TOO MANY HITS. I'M OUT."},
	"fail.reason_bonk": {
		"zh": "",
		"en": ""},
	"fail.line_bonk": {
		"zh": "喂，加把劲呀",
		"en": "HEY — PICK IT UP!"},
	"fail.line_bonk_turtle": {
		"zh": "你也不想我一直是个龟壳吧？",
		"en": "YOU DON'T WANT ME STUCK AS A SHELL FOREVER, DO YOU?"},
	"fail.again": {"zh": "再来一次", "en": "ONE MORE TIME"},
	"fail.menu": {"zh": "返回主菜单", "en": "MAIN MENU"},
	"result.title": {"zh": "我们追到魔法师了吗？", "en": "DID WE CATCH THE WIZARD?"},
	"result.chase_caught": {"zh": "追到了！", "en": "GOT HIM!"},
	"result.catch_story": {
		"zh": "原来那是他不小心掉落的药水。他和我们道了歉，还说要请我们吃最美味的饭团。那好吧，我们就勉为其难地同意吧。",
		"en": "THE POTION WAS AN ACCIDENT - HE APOLOGISED AND PROMISED US THE BEST RICE BALLS EVER. FINE. WE'LL ALLOW IT."},
	"zone.name.1": {"zh": "海岸", "en": "COAST"},
	"zone.name.2": {"zh": "水道", "en": "CANAL"},
	"zone.name.3": {"zh": "码头", "en": "DOCKS"},
	"rice.turtle_after": {"zh": "这么高我可吃不到，下次分我一点",
		"en": "TOO HIGH FOR ME - SHARE NEXT TIME!"},
	"rice.hint": {"zh": "能让我们跑的更快", "en": "MAKES US FASTER"},
	"tutorial.close": {"zh": "先追上那个魔法师！", "en": "LET'S CATCH THAT WIZARD!"},
	"shark.cameo": {"zh": "小子，你来错了地盘！", "en": "KID - WRONG TURF!"},
	"shark.taunt": {"zh": "可以啊居然能走到这里，小弟们给我上！",
		"en": "NOT BAD, MAKING IT THIS FAR - BOYS, GET THEM!"},
	"shark.exit": {"zh": "到此为止！", "en": "THIS IS WHERE IT ENDS!"},
	"result.chase_result": {
		"zh": "看起来没有",
		"en": "DOESN'T LOOK LIKE IT"},
	"result.sync": {"zh": "默契度", "en": "SYNC"},
	"result.time_line": {"zh": "本次用时 {0} 分 {1} 秒",
		"en": "RUN TIME {0}m {1}s"},
	"result.time": {"zh": "追了 {0} 秒", "en": "{0} s CHASE"},
	"result.total": {"zh": "这局 {0} 分", "en": "{0} POINTS THIS RUN"},
	"result.passes": {"zh": "越过 {0} 个障碍", "en": "{0} CLEARED"},
	"result.table_item": {"zh": "得分项目", "en": "ITEM"},
	"result.table_count": {"zh": "次数", "en": "COUNT"},
	"result.table_points": {"zh": "单次", "en": "EACH"},
	"result.table_subtotal": {"zh": "小计", "en": "SUBTOTAL"},
	"result.table_total": {"zh": "总计", "en": "TOTAL"},
	"result.score_clean": {"zh": "普通通过", "en": "CLEAN PASS"},
	"result.score_precise": {"zh": "精准动作", "en": "PRECISE"},
	"result.score_bro_dive": {"zh": "BRO DIVE", "en": "BRO DIVE"},
	"result.score_bro_ollie": {"zh": "BRO OLLIE", "en": "BRO OLLIE"},
	"result.score_relay_perfect": {"zh": "完美接力", "en": "RELAY PERFECT"},
	"result.score_relay_clever": {"zh": "巧妙接力", "en": "RELAY CLEVER"},
	"result.score_snack_switch": {"zh": "喂食切人", "en": "SNACK SWITCH"},
	"result.score_rescue_switch": {"zh": "救援切人", "en": "RESCUE SWITCH"},
		"result.score_showtime": {"zh": "SHOWTIME", "en": "SHOWTIME"},
	"result.score_mistake": {"zh": "失误", "en": "MISTAKE"},
	"result.score_joint": {"zh": "联合事故", "en": "JOINT ACCIDENT"},
	"result.score_floor": {"zh": "0 分保底调整", "en": "ZERO-FLOOR ADJUSTMENT"},

	# G17：结算页的“下次试试”。只给一条，按 next_try_key() 的优先级挑。
	"result.try_combo": {
		"zh": "",
		"en": ""},
	"result.try_snack": {
		"zh": "",
		"en": ""},
	"result.try_line": {"zh": "我们少点失误，说不定就能追上他了。", "en": "FEWER MISTAKES AND WE'LL CATCH HIM."},
	"result.try_rescue": {
		"zh": "",
		"en": ""},
	"result.mistakes": {"zh": "摔了 {0} 次", "en": "{0} SPILLS"},
	"result.next_goal_clean": {
		"zh": "下一目标：S 需要 0 次失误（本局 {0} 次）",
		"en": "NEXT GOAL: S REQUIRES 0 MISTAKES (THIS RUN: {0})"},
	"result.next_goal_score": {
		"zh": "下一目标：S 需要 8000 分以上",
		"en": "NEXT GOAL: S NEEDS 8000+"},
	"result.best": {
		"zh": "最快用时 {0} 秒 · 最少摔倒 {1} 次 · 最长连击 {2}",
		"en": "BEST {0} s · FEWEST SPILLS {1} · BEST STREAK {2}"},
	"result.new_time": {"zh": "新纪录", "en": "NEW RECORD"},
	"result.new_streak": {"zh": "连击新高", "en": "NEW STREAK"},
	"result.again": {"zh": "再来一次", "en": "AGAIN"},
	"result.menu": {"zh": "返回主菜单", "en": "MAIN MENU"},
						"result.cousin_S": {
		"zh": "龟壳：行啊，这次没把我甩下去。",
		"en": "SHELL: NICE. YOU DIDN'T DROP ME THIS TIME."},
	"result.cousin_A": {
		"zh": "龟壳：不错，魔法师的影子快摸到了。",
		"en": "SHELL: CLOSE. WE ALMOST HAD THAT WIZARD."},
	"result.cousin_B": {
		"zh": "龟壳：还行，方向没跑偏。",
		"en": "SHELL: NOT BAD. STILL HEADING THE RIGHT WAY."},
	"result.cousin_C": {
		"zh": "龟壳：你是在追魔法师还是追鱼？",
		"en": "SHELL: ARE WE CHASING THE WIZARD OR THE FISH?"},
	"result.cousin_D": {
		"zh": "龟壳：先把我捡起来，再谈追不追。",
		"en": "SHELL: PICK ME UP FIRST. THEN WE TALK."},
			"feedback.catch_start": {
		"zh": "",
		"en": ""},
	"feedback.catch_fail": {
		"zh": "没接住……",
		"en": "MISSED..."},
}
