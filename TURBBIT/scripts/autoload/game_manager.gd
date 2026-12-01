extends Node
## 全局状态：游戏流程、控制权、计时、调试数据。
## 控制权与角色状态由 race 场景每帧写回，这里只保存可观察值。

const Tuning = preload("res://scripts/systems/tuning.gd")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")

enum GameState { MENU, RUNNING, PAUSED, RESULT, FAILED }

signal accident(reason: String)
signal pickup_success
signal rescue_done
signal hint(text: String)
signal center_message(text: String, color: Color)
## 干净通过 / BRO PASS 的短反馈，和“首次介绍”分开，避免重复教学。
signal feedback(text: String, kind: String)
signal prompt(text: String)
## PHASE-FIX：兄弟对话提示；who 是说话者，HUD 用小头像显示。
signal bro_say(who: String, text: String)
## BRO METER 三格共享事故槽：每涨一格、满格各发一次。
signal bro_meter_changed(slots: int)
## SHIFT 电击的表现接口（TBB-SHIFT-CORE-02 §8）：只在玩家真正换人那一帧发出。
## 订阅者只做视觉/音效，不得改控制、不得阻塞输入、不得加冷却/惩罚。
signal shift_shocked(from_who: String, to_who: String)

const MENU_SCENE := "res://scenes/menu.tscn"
const RACE_SCENE := "res://scenes/race.tscn"
const RESULT_SCENE := "res://scenes/result.tscn"
const FAIL_SCENE := "res://scenes/fail.tscn"
const STORY_SCENE := "res://scenes/opening_comic.tscn"
const TUTORIAL_SCENE := "res://scenes/tutorial.tscn"
const BEST_PATH := "user://best.json"
const STORY_PATH := "user://story.json"
## 开场漫画的版本号：改了内容就 +1，旧存档会重播一次开场。
const STORY_VERSION := 4
## 分数表改版：旧档的 best_score 用的是另一套计分，和新表不可比。
## 只丢弃最高分，最佳时间/事故/连胜继续保留。
const SCORE_MODEL := 2

var state: GameState = GameState.MENU
## P1-B：制作人测试入口。菜单写模式，producer_case 读取；测试期间不写纪录。
var producer_mode := ""
var test_no_best := false
## AUDIO-DEBUG：音乐试玩时拦截所有失败页。
var audio_debug_god := false
## FEEL-11：首次启动先看 7 格连环画，再进 60–90 s 教学；之后直接比赛。
var story_seen := false
## 开场分镜本次运行是否已经播过（重开不再强制看 5 秒）。
var intro_played := false
var tutorial_done := false
## 首次流程（漫画→开场→教学）完整走完后才落盘；中途退出不算完成。
var story_flow_done := false
## 主菜单“剧情回顾”：只重播漫画，结束后回主菜单，不动进度。
## PHASE-FIX：教学→正赛时让比赛场景从黑场淡入。
var race_fade_in := false
var current_control: String = "rabbit"
var has_shifted: bool = false
var shift_count: int = 0
## FEEL-09 P0-C：成功换手后的短锁定。第一次换仍然立刻生效；
## 锁定期内按 SHIFT 会排队，解锁后补发一次（不吞输入）。
## 失控会临时把锁拉长到 0.8 s；合拍 flow 则会短暂跳过换手冷却。
const SHIFT_LOCK_TIME := 0.35
var shift_lock_t: float = 0.0
## 失控惩罚：锁定期内按 SHIFT 会排队，解锁后立刻执行，不把输入吞掉。
var shift_queued := false
## 合拍奖励：短暂允许连续切换，并跳过成功换手的 0.35 s 冷却。
var flow_shift_free := false
var race_time: float = 0.0
var rabbit_state: String = "RIDING"
var turtle_state: String = "CRUISING"
var mount_state: String = "RIDING"
var oxygen: float = Tuning.OXYGEN_MAX
var oxygen_phase: String = "SAFE"
var turtle_speed: float = 220.0
var accident_state: String = "NONE"
var accident_count: int = 0
## 2026-11-30（制作人）：给制作人员名单的成绩单——按“障碍 / 落水 / 缺氧”粗分。
var hit_obstacle := 0
var hit_water := 0
var hit_oxygen := 0
var pickup_count: int = 0
var slide_progress: float = 0.0
var pickup_window: bool = false
var rabbit_phase: String = "RIDING"
var turtle_phase: String = "CRUISING"
var combo: int = 0
var combo_max: int = 0
var showtime_count: int = 0
var showtime_active: bool = false

# ---- 阶段 3：区域、评分、结算与个人纪录。 ----
var zone: int = 1
var zone_name_text: String = "SUNNY COAST"
var zones_visited: Dictionary = {1: true}
var rabbit_casualties: int = 0
var turtle_failures: int = 0
var perfect_cooperation: int = 0
var perfect_streak: int = 0
var best_streak: int = 0
var total_score: int = 0
var grade: String = ""
var grade_name: String = ""
## 2026-11-23：S 等级 = 真的追上魔法师（54/54），不再按分数给 S。
var caught_wizard := false
var finish_time: float = 0.0
var finished: bool = false
var new_best_time := false
var new_best_score := false
var new_best_streak := false

var best_time: float = -1.0
var best_accidents: int = -1
var best_score: int = -1
var best_streak_record: int = 0

# ---- 阶段 4：BRO METER（三格共享事故槽）与指令里的分数表。 ----
## 旧 BRO METER 数值仅保留给历史探针/测试读取；正式流程不再充能或显示。
var bro_meter: int = 0
## FEEL-24：一次失误生成一次可读的抱怨事件；旧 MISCHIEF 已移除，
## 这里保留为测试/Showtime 清理用的兼容状态。
var complaint_role := ""
var complaint_t := 0.0
var failure_reason := ""
## 失败页按角色显示：BONK_OUT 是乌龟，OXYGEN_OUT 是兔子。
var failure_role := ""
## FEEL-25：频繁落水造成的“气短”层数；不显示数字，靠气泡/动作表达。
var waterlogged := 0
var waterlogged_t := 0.0
## 兼容旧探针：真正的联合事故由 race 的双人危险检测触发，不再由 BRO 满格触发。
var bro_joint_pending := false
var joint_accident_count: int = 0
var combo_dive_count: int = 0
var combo_ollie_count: int = 0
var clean_pass_count: int = 0
## §七-9：主动救援成功次数（只在 _rescue_catch 里加，计时器修复不算）。
var rescue_success_count: int = 0
## G16：亲手喂到（操控乌龟时吃到食物）次数。兔子在骑时自动吃的不算。
var snack_switch_count: int = 0
## 2026-11-26：饭团改成库存制（0–3），按 E 吃。
## 逐笔分数（reason/points），给测量与结算核对用；只保留最近若干笔。
var score_log: Array = []


func _ready() -> void:
	_bind_inputs()
	_load_best()
	_load_story()


func _process(delta: float) -> void:
	if state == GameState.RUNNING:
		race_time += delta


## FEEL-09 P0-C：锁定按比赛模拟时间走。由 race._physics_process 调用，
## 这样 30/60/120 Hz 与测试里的手动步进都一致；暂停/开场不推进。
func tick_shift_lock(delta: float) -> void:
	var was_locked := shift_lock_t > 0.0
	shift_lock_t = maxf(shift_lock_t - delta, 0.0)
	if was_locked and shift_lock_t <= 0.0 and shift_queued:
		shift_queued = false
		toggle_control()


func _bind_inputs() -> void:
	var keys := {
		"shift": [KEY_SHIFT],
		"boost": [KEY_RIGHT],
		"pop": [KEY_SPACE],
		"up": [KEY_UP],
		"down": [KEY_DOWN],
		"left": [KEY_LEFT],
		"right": [KEY_RIGHT],
		"pause": [KEY_ESCAPE],
		"restart": [KEY_R],
		"confirm": [KEY_ENTER],
		"menu": [KEY_M],
	}
	for action in keys.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in keys[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shift"):
		toggle_control()
	elif event.is_action_pressed("pause"):
		toggle_pause()
	elif event.is_action_pressed("restart"):
		# 2026-11-28（制作人）：结算页不响应 R/M，重开与返回只走页面上的按钮。
		if state == GameState.RUNNING or state == GameState.PAUSED:
			start_race()
	elif event.is_action_pressed("menu"):
		if state == GameState.PAUSED:
			go_to_menu()


## 每次启动游戏：第一次按 START 固定走「漫画 → 开场动画 → 教学/比赛」。
## 同一局里重开/回菜单不再重播（opening_flow_done 只在本次运行有效）。
var opening_flow_done := false


func start_game_flow() -> void:
	print("FLOW start opening_flow_done=", opening_flow_done,
		" tutorial_done=", tutorial_done)
	if not opening_flow_done:
		opening_flow_done = true
		state = GameState.MENU
		get_tree().change_scene_to_file(STORY_SCENE)
		return
	if not tutorial_done:
		start_tutorial()
		return
	start_race()


func start_tutorial() -> void:
	_reset_run()
	test_no_best = true
	state = GameState.RUNNING
	get_tree().change_scene_to_file(TUTORIAL_SCENE)


## 切场景前先在空闲时把 PackedScene 装好，切的时候只做 instantiate。
static var _packed_cache := {}


func prewarm_scene(path: String) -> void:
	if _packed_cache.has(path):
		return
	if OS.has_feature("web"):
		# Web 单线程构建没有后台加载线程：同步装一次，发生在菜单空闲期。
		var ps := load(path) as PackedScene
		if ps != null:
			_packed_cache[path] = ps
		return
	var st := ResourceLoader.load_threaded_get_status(path)
	if st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(path, "PackedScene", false)
		return
	if st == ResourceLoader.THREAD_LOAD_LOADED:
		_packed_cache[path] = ResourceLoader.load_threaded_get(path)


func change_scene(path: String) -> void:
	# 先压黑再切：加载那一瞬的卡顿被黑场盖住，不再“卡在换场景”。
	_fade_switch(path)


func _fade_switch(path: String) -> void:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 200
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var rect := ColorRect.new()
	rect.color = Color(0.02, 0.045, 0.07, 0.0)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	tree.root.add_child(layer)
	var tw := rect.create_tween()
	tw.tween_property(rect, "color:a", 1.0, 0.15)
	await tw.finished
	if _packed_cache.has(path):
		tree.change_scene_to_packed(_packed_cache[path])
	else:
		tree.change_scene_to_file(path)
	await tree.process_frame
	await tree.process_frame
	var tw2 := rect.create_tween()
	tw2.tween_property(rect, "color:a", 0.0, 0.18)
	await tw2.finished
	layer.queue_free()


func start_race() -> void:
	# 2026-12-01（制作人）：从暂停菜单重开也要恢复音频——否则新场景的音乐
	# 是"播放中但被暂停"，听感就是"BGM 没了"。
	MusicManager.set_paused(false)
	AudioManager.set_paused(false)
	_reset_run()
	# 从正式流程进来时故事/教学已经看过；直接重开也跳过它们，避免重复错乱。
	story_seen = true
	tutorial_done = true
	save_story()
	test_no_best = false
	state = GameState.RUNNING
	change_scene(RACE_SCENE)


func go_to_menu() -> void:
	AudioManager.stop_all()
	# 2026-12-02（制作人）：从暂停菜单回主菜单必须解除音频暂停，
	# 否则菜单 play("menu") 的新音乐会一启动就被冻住——菜单/设置/名单全静音。
	MusicManager.set_paused(false)
	AudioManager.set_paused(false)
	state = GameState.MENU
	change_scene(MENU_SCENE)


func finish_race() -> void:
	AudioManager.stop_all()
	MusicManager.set_paused(false)
	AudioManager.set_paused(false)
	state = GameState.RESULT
	change_scene(RESULT_SCENE)


## FEEL-15：氧气耗尽不是普通结算，也不能写最佳纪录；独立失败画面只允许重开/回菜单。
func finish_failure(reason: String = "OXYGEN_OUT") -> void:
	if audio_debug_god:
		state = GameState.RUNNING
		accident_state = "NONE"
		oxygen = Tuning.OXYGEN_MAX
		return
	AudioManager.stop_all()
	MusicManager.set_paused(false)
	AudioManager.set_paused(false)
	# 2026-12-01（制作人）：失败页结算不要旧的触发音效。
	if state == GameState.FAILED:
		return
	failure_reason = reason
	if failure_role == "":
		failure_role = "turtle" if reason == "BONK_OUT" else "rabbit"
	test_no_best = true
	finished = false
	state = GameState.FAILED
	change_scene(FAIL_SCENE)


func toggle_control() -> void:
	if state != GameState.RUNNING:
		return
	# FEEL-22：冲线演出已经结算，别再让 SHIFT 改控制权；结算页的重开不受影响。
	if finished:
		return
	# 主动救援是唯一允许在事故中换人的状态：玩家必须切到乌龟把兔子接上来。
	if accident_state != "NONE" and accident_state != "RABBIT_WATER" \
			and accident_state != "RABBIT_AIR" \
			and accident_state != "RABBIT_SLIP" \
			and accident_state != "TURTLE_REEF":
		return
	# FEEL-09 P0-C：成功换手后 0.20 s 锁定。锁定期内不排队、不延迟补发；
	# 给一条轻量反馈，避免玩家以为按键丢了。
	if shift_lock_t > 0.0:
		shift_queued = true
		feedback.emit(Locale.t("feedback.shift_lock"), "shift")
		return
	shift_queued = false
	var from_who := current_control
	current_control = "rabbit" if current_control == "turtle" else "turtle"
	# 2026-11-28（制作人）：换人用新 shift 的**前半段**——只有那一下弹橡皮的
	# “波”，后面的 squeak/亮光不要（已裁成 0.20 s）。
	AudioManager.play("shift", -8.0, false, 0.94)
	# FEEL-25：切到抱怨角色只阻止 MISCHIEF，不再瞬间抹掉抱怨状态；
	# 抱怨窗口自然过期，或由 فعال MISCHIEF 结束清除。
	has_shifted = true
	shift_count += 1
	shift_lock_t = 0.0 if flow_shift_free else SHIFT_LOCK_TIME
	shift_shocked.emit(from_who, current_control)


func set_control(who: String) -> void:
	if who == current_control:
		return
	current_control = who
	has_shifted = true


func toggle_pause() -> void:
	if state == GameState.RUNNING:
		state = GameState.PAUSED
		AudioManager.set_paused(true)
		# 2026-12-02（制作人）：暂停/设置继续放正赛音乐——否则拖音乐音量
		# 条完全听不出变化；暂停页和设置页复用当前区域的音乐。
		AudioManager.play_or("ui_pause", "", -6.0)
	elif state == GameState.PAUSED:
		state = GameState.RUNNING
		AudioManager.set_paused(false)
		AudioManager.play_or("ui_resume", "", -6.0)
	# 主菜单的 ESC 由菜单自己处理（弹退出确认），这里不直接退出游戏。


func _reset_run() -> void:
	current_control = "rabbit"
	has_shifted = false
	shift_count = 0
	shift_lock_t = 0.0
	shift_queued = false
	flow_shift_free = false
	race_time = 0.0
	rabbit_state = "RIDING"
	turtle_state = "CRUISING"
	mount_state = "RIDING"
	oxygen = Tuning.OXYGEN_MAX
	oxygen_phase = "SAFE"
	turtle_speed = 220.0
	accident_state = "NONE"
	accident_count = 0
	hit_obstacle = 0
	hit_water = 0
	hit_oxygen = 0
	caught_wizard = false
	pickup_count = 0
	slide_progress = 0.0
	pickup_window = false
	rabbit_phase = "RIDING"
	turtle_phase = "CRUISING"
	combo = 0
	combo_max = 0
	showtime_count = 0
	showtime_active = false
	zone = 1
	zone_name_text = "SUNNY COAST"
	zones_visited = {1: true}
	rabbit_casualties = 0
	turtle_failures = 0
	perfect_cooperation = 0
	perfect_streak = 0
	best_streak = 0
	total_score = 0
	grade = ""
	grade_name = ""
	finish_time = 0.0
	finished = false
	new_best_time = false
	new_best_score = false
	new_best_streak = false
	bro_meter = 0
	bro_joint_pending = false
	complaint_role = ""
	complaint_t = 0.0
	waterlogged = 0
	waterlogged_t = 0.0
	failure_reason = ""
	failure_role = ""
	last_mistake_role = ""
	joint_accident_count = 0
	combo_dive_count = 0
	combo_ollie_count = 0
	clean_pass_count = 0
	rescue_success_count = 0
	snack_switch_count = 0
	score_log.clear()


func state_name() -> String:
	return GameState.keys()[state]


## G17：结算页「下次试试」只读本局计数，按优先级挑一条最可能让人想再来一次的建议。
## 连招是核心动作，所以先教；喂食每区都有机会；救援只在真摔过又没救回时才提。
## 纯函数：不读写本局任何状态，三条都不缺就返回空串（结算页整行不显示）。
func next_try_key() -> String:
	if combo_dive_count + combo_ollie_count == 0:
		return "result.try_combo"
	if snack_switch_count == 0:
		return "result.try_snack"
	if accident_count > 0 and rescue_success_count == 0:
		return "result.try_rescue"
	return ""


# ---- 阶段 3：事件记账。 ----

func note_zone(id: int, name: String) -> void:
	zone = id
	zone_name_text = name
	zones_visited[id] = true


## 统一的失误记账（Phase G）：所有“有效失误”只走这一条路——
## 兔子撞障碍、乌龟撞浪、落水/翻壳等事故都记 1 格 BRO METER、扣 100 分。
## BRO METER 是唯一的持续惩罚；daze_time 只做短硬直，不许再记第二笔。
func note_mistake(reason: String, role: String = "") -> void:
	var who := role
	if who == "":
		who = _role_for_reason(reason)
	last_mistake_role = who
	accident_count += 1
	match reason:
		"RABBIT_WATER", "RABBIT_AIR":
			hit_water += 1
		"OXYGEN_OUT":
			hit_oxygen += 1
		_:
			hit_obstacle += 1
	perfect_streak = 0
	add_score(-100, "mistake:" + reason)
	if who not in ["rabbit", "turtle"]:
		return
	# FEEL-24：一次失误生成一次可读的抱怨事件；旧 MISCHIEF 不再消费它，
	# 保留给历史探针/Showtime 清理测试读取。
	complaint_role = who
	complaint_t = 7.0


var last_mistake_role := ""


func _role_for_reason(reason: String) -> String:
	if reason.begins_with("RABBIT") or reason == "OXYGEN_OUT":
		return "rabbit"
	if reason.begins_with("TURTLE"):
		return "turtle"
	return ""


func oxygen_capacity() -> float:
	return maxf(Tuning.OXYGEN_MAX - 0.5 * float(waterlogged), 4.5)


func oxygen_drain_scale() -> float:
	return 1.0 + 0.12 * float(waterlogged)


## PHASE3：氧气数值只由这里写。其他模块提交“设定/抬高/增加”或调用消耗/恢复规则。
func set_oxygen(value: float) -> void:
	oxygen = maxf(value, 0.0)


func raise_oxygen(value: float) -> void:
	oxygen = maxf(oxygen, value)


func add_oxygen(value: float) -> void:
	oxygen = clampf(oxygen + value, 0.0, oxygen_capacity())


## 消耗规则唯一入口：只由落水/救援调用，骑壳下潜不走这里。
func drain_oxygen(dt: float) -> void:
	oxygen = maxf(oxygen - dt * Tuning.OXYGEN_DRAIN * oxygen_drain_scale(), 0.0)


## 恢复规则唯一入口。
func recover_oxygen(dt: float) -> void:
	oxygen = minf(oxygen + dt * Tuning.OXYGEN_RECOVER, oxygen_capacity())


func note_fall() -> void:
	waterlogged = mini(waterlogged + 1, 3)
	waterlogged_t = 0.0
	if waterlogged == 1:
		feedback.emit(Locale.t("feedback.waterlogged"), "hit")


func tick_waterlogged(delta: float) -> void:
	# 连续约 30 秒不落水，恢复一层；不靠隐藏数字制造无限负循环。
	waterlogged_t += delta
	if waterlogged > 0 and waterlogged_t >= 30.0:
		waterlogged -= 1
		waterlogged_t = 0.0


func note_accident(reason: String, role: String = "") -> void:
	if reason in ["RABBIT_SLIP", "RABBIT_WATER", "RABBIT_AIR", "OXYGEN_OUT"]:
		rabbit_casualties += 1
	elif reason == "TURTLE_REEF":
		turtle_failures += 1
	note_mistake(reason, role)


## CORE-FEEL-08 P0-B：事故分级。
## 轻 = 还在壳上、只是短硬直（0.8 s 自己站起来，不丢骑乘、不强制换人）；
## 重 = 离开壳 / 整组停摆，需要救援或等演出结束。
## 分级只影响“玩家读到的重量”（横幅颜色/停留时间），不改任何判定与计时。
const ACCIDENT_SEVERITY := {
	"RABBIT_HIT": "minor",
	"RABBIT_STUN": "minor",
	# 乌龟层失误（浪击/下潜太晚）不算 accident_state，但同样只记一格、可立刻继续操作。
	"TURTLE_WAVE": "minor",
	"TURTLE_DIVE_LATE": "minor",
	"RABBIT_SLIP": "severe",
	"RABBIT_WATER": "severe",
	"RABBIT_AIR": "severe",
	"TURTLE_REEF": "severe",
	"OXYGEN_OUT": "severe",
	"BRO_BREAK": "severe",
}


func accident_severity(reason: String) -> String:
	return String(ACCIDENT_SEVERITY.get(reason, "severe"))


## 联合惩罚/Showtime 结束时清空旧压力状态；走神度由 race 自己维护，不在这里清。
func clear_bro_meter() -> void:
	bro_meter = 0
	bro_joint_pending = false
	complaint_role = ""
	complaint_t = 0.0
	waterlogged = 0
	waterlogged_t = 0.0
	bro_meter_changed.emit(bro_meter)


# ---- 阶段 4：指令里的分数表（同一次动作只记一笔）。 ----

func add_score(points: int, reason: String) -> void:
	total_score = maxi(total_score + points, 0)
	score_log.append({"reason": reason, "points": points})
	if score_log.size() > 240:
		score_log.pop_front()


func note_clean_pass() -> void:
	clean_pass_count += 1
	add_score(100, "clean")
	perfect_cooperation += 1
	perfect_streak += 1
	best_streak = maxi(best_streak, perfect_streak)


## 精准动作（跳/趴/潜/跃）或两种连招。连招整段完成才调用，不给“半套”分。
func note_precise_pass(kind: String) -> void:
	clean_pass_count += 1
	perfect_cooperation += 1
	perfect_streak += 1
	best_streak = maxi(best_streak, perfect_streak)
	match kind:
		"FLOATING_LOG":
			combo_dive_count += 1
			add_score(250, "bro_dive")
		"HIGH_WALL":
			combo_ollie_count += 1
			add_score(300, "bro_ollie")
		_:
			add_score(150, "precise:" + kind)


func note_showtime() -> void:
	# Showtime 结束不清完美连胜；只有事故才清。
	pass


func finalize_run() -> void:
	if finished:
		return
	finished = true
	finish_time = race_time
	# STAGE 4 起分数按动作逐笔累计（见 add_score / note_precise_pass），
	# 冲线时不再按时间/连击重算，等待或拖延不会加一分。
	grade = grade_for_score(total_score, accident_count)
	grade_name = grade_title(grade)
	# P1-B：制作人测试入口不写正式纪录。场景本身也会 test_no_finish，
	# 这里再兜一层，防止手动改 world_end 或误触结算时污染 best.json。
	if not test_no_best:
		_update_best()
		_save_best()


func grade_for_score(score: int, accidents: int = -1) -> String:
	if caught_wizard:
		return "S"
	if accidents >= 0:
		if accidents <= 2 and score >= 6500:
			return "A"
		if accidents <= 5 and score >= 5000:
			return "B"
		if accidents <= 8 and score >= 3000:
			return "C"
		return "D"
	if score >= 6500:
		return "A"
	if score >= 5000:
		return "B"
	if score >= 3000:
		return "C"
	return "D"


func grade_title(g: String) -> String:
	# 显示文案统一走 Locale；这里只决定等级。
	return Locale.grade_title(g)


func _update_best() -> void:
	new_best_time = best_time < 0.0 or finish_time < best_time
	new_best_score = total_score > best_score
	new_best_streak = best_streak > best_streak_record
	if new_best_time:
		best_time = finish_time
	# GDD 12.4 的计分按全部事故计罚；最好纪录必须用同一口径，
	# 否则硬直（RABBIT_STUN）不进 best_accidents，结算里的“最佳事故数”会偏乐观。
	var accidents := accident_count
	if best_accidents < 0 or accidents < best_accidents:
		best_accidents = accidents
	if new_best_score:
		best_score = total_score
	if new_best_streak:
		best_streak_record = best_streak


func _load_best() -> void:
	if not FileAccess.file_exists(BEST_PATH):
		return
	var file := FileAccess.open(BEST_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	best_time = float(parsed.get("best_time", -1.0))
	best_accidents = int(parsed.get("best_accidents", -1))
	best_score = int(parsed.get("best_score", -1))
	best_streak_record = int(parsed.get("best_streak", 0))
	# 没写 model 的档就是旧计分；最高分作废，别的纪录保留。
	if int(parsed.get("score_model", 1)) != SCORE_MODEL:
		best_score = -1


func _save_best() -> void:
	var file := FileAccess.open(BEST_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"score_model": SCORE_MODEL,
		"best_time": best_time,
		"best_accidents": best_accidents,
		"best_score": best_score,
		"best_streak": best_streak_record,
	}))
	file.close()


func best_path_absolute() -> String:
	return ProjectSettings.globalize_path(BEST_PATH)


func _load_story() -> void:
	if not FileAccess.file_exists(STORY_PATH):
		return
	var file := FileAccess.open(STORY_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	story_seen = bool(parsed.get("story_seen", false))
	intro_played = bool(parsed.get("intro_played", false))
	tutorial_done = bool(parsed.get("tutorial_done", false))
	# 只有教学完成才算首次流程完成；旧档没有这个字段时按 tutorial_done 推断。
	story_flow_done = bool(parsed.get("story_flow_done", tutorial_done))
	# 制作人 2026-11-24：换了一版开场连环画后，旧档会永远跳过它。
	# 存档带版本号：版本一变，开场漫画重播一次（教学不会重播）。
	if int(parsed.get("story_version", 0)) < STORY_VERSION:
		story_seen = false
		story_flow_done = false
		intro_played = false


func save_story() -> void:
	# 中途退出时只保存真实进度；story_flow_done 只在 tutorial_done 时为 true。
	story_flow_done = tutorial_done
	var file := FileAccess.open(STORY_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"story_seen": story_seen,
		"intro_played": intro_played,
		"tutorial_done": tutorial_done,
		"story_flow_done": story_flow_done,
		"story_version": STORY_VERSION,
	}))
	file.close()
