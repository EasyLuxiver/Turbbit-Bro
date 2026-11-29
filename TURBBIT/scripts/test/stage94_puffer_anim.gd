extends Node
## 11.24 新河豚：4 张关键图（小 / 561 / 600 / 最大）+ 距离驱动实时缩放，
## 前一半进度撑住小，0.50→0.74 一口气胀到最大，再 1.045 过冲 → 0.99 回落 → 1.0 撑住。
const LevelData = preload("res://scripts/systems/level_data.gd")
const RaceScript = preload("res://scripts/race.gd")
const EXPECTED := [
	"res://assets/art/puffer1124_00.png",
	"res://assets/art/puffer1124_01.png",
	"res://assets/art/puffer1124_02.png",
	"res://assets/art/puffer1124_03.png",
]
const SPEED := 220.0
var is_runner := false
var race: Node


func _ready() -> void:
	if not is_runner:
		var runner := Node.new()
		runner.set_script(get_script())
		runner.set("is_runner", true)
		get_tree().root.add_child.call_deferred(runner)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await _run()


func _run() -> void:
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 8:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	race.test_no_lessons = true

	var ok := true
	var frames: Array = race.get("_art_puffer_frames")
	ok = _check("frame_count", frames.size() == EXPECTED.size(),
		"%d/%d" % [frames.size(), EXPECTED.size()]) and ok
	for i in mini(frames.size(), EXPECTED.size()):
		var tex := frames[i] as Texture2D
		var path := tex.resource_path if tex != null else "<null>"
		ok = _check("frame_%d_path" % (i + 1), path == EXPECTED[i], path) and ok

	# 最大身体高沿用旧丝滑帧的 245 px（480x360 画布），游戏里尺寸不跳。
	ok = _check("max_body_h", float(RaceScript.PUFFER_TEX_H[3]) == 245.0,
		str(RaceScript.PUFFER_TEX_H[3])) and ok

	# 距离采样：小状态保持 → 胀气 → 最大 → 撑住。
	var samples := [
		# lead, 期望纹理序号, 期望缩放下限, 期望缩放上限
		[650.0, 0, 0.999, 1.001],
		[580.0, 0, 0.999, 1.001],
		[560.0, 0, 0.999, 1.001],
		[545.0, 0, 1.01, 1.11],
		[535.0, 1, 0.999, 1.08],
		[530.0, 2, 0.999, 1.02],
		[525.0, 3, 0.999, 1.046],
		[520.0, 3, 0.999, 1.046],
		[510.0, 3, 0.985, 1.0],
		[503.0, 3, 0.999, 1.006],
		[100.0, 3, 0.999, 1.001],
		[-100.0, 3, 0.999, 1.001],
	]
	for sample in samples:
		var lead := float(sample[0])
		var pose: Dictionary = race._puffer_pose_for_lead(lead)
		var tex := pose.get("tex") as Texture2D
		var path := tex.resource_path if tex != null else "<null>"
		var want_idx := int(sample[1])
		ok = _check("lead_%.0f_tex" % lead, path == EXPECTED[want_idx],
			"got=%s want=%s" % [path, EXPECTED[want_idx]]) and ok
		var sc: Vector2 = pose.get("scale", Vector2.ZERO)
		ok = _check("lead_%.0f_scale" % lead,
			sc.x >= float(sample[2]) - 0.0001 and sc.x <= float(sample[3]) + 0.0001,
			"%.3f" % sc.x) and ok

	# 嘭的窗口：0.50→0.74 的进度 = 24 px，220 px/s 下约 0.11 s。
	var pop_sec := (0.74 - 0.50) * RaceScript.PUFFER_EXPAND_DIST / SPEED
	ok = _check("pop_under_020", pop_sec <= 0.20, "%.3f s" % pop_sec) and ok
	# 前一半进度撑住小，玩家能看清“还没鼓”。
	ok = _check("small_hold", float(RaceScript.PUFFER_KEYS[1][0]) >= 0.45,
		str(RaceScript.PUFFER_KEYS[1][0])) and ok

	var g := LevelData.build_group({"group": "probe_puffer", "zone": 1,
		"kind": "SURFACE_ROCK", "x": 1200.0, "w": 120.0, "identity": "sea_rock"})
	race.load_level([g], [])
	ok = _check("puffer_group", String(g.get("identity", "")) == "sea_rock",
		String(g.get("identity", ""))) and ok

	print("PUFFER ANIM: " + ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)


func _check(name: String, pass_condition: bool, detail: String) -> bool:
	print("  %s: %s (%s)" % [name, "PASS" if pass_condition else "FAIL", detail])
	return pass_condition
