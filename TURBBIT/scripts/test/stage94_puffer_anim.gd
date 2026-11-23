extends Node
## 河豚丝滑版：4 张关键美术帧、7 个姿势（末尾用同一张 04 做过冲/回落/微沉）。
const LevelData = preload("res://scripts/systems/level_data.gd")
const RaceScript = preload("res://scripts/race.gd")
const EXPECTED := [
	"res://assets/art/puffer_anim_01_runtime.png",
	"res://assets/art/puffer_anim_02_runtime.png",
	"res://assets/art/puffer_anim_03_runtime.png",
	"res://assets/art/puffer_anim_04_runtime.png",
	"res://assets/art/puffer_anim_04_runtime.png",
	"res://assets/art/puffer_anim_04_runtime.png",
	"res://assets/art/puffer_anim_04_runtime.png",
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

	# 进入视野时小，靠近玩家时最大；过掉之后保持最大。
	var samples := [
		[650.0, 0], [590.0, 0], [580.0, 0], [575.0, 1],
		[560.0, 2], [550.0, 3], [540.0, 4], [520.0, 5],
		[510.0, 5], [500.0, 6], [100.0, 6], [-100.0, 6],
	]
	var overshoot: Vector2 = RaceScript.PUFFER_STAGE_SCALE[3]
	ok = _check("overshoot_scale", overshoot.x >= 1.07 and overshoot.y >= 1.10,
		str(overshoot)) and ok
	var final_scale: Vector2 = RaceScript.PUFFER_STAGE_SCALE[6]
	ok = _check("final_scale", final_scale == Vector2.ONE, str(final_scale)) and ok
	for sample in samples:
		var lead := float(sample[0])
		var want := int(sample[1])
		var got := int(race._puffer_frame_for_lead(lead))
		ok = _check("lead_%.0f" % lead, got == want, "got=%d want=%d" % [got, want]) and ok

	# 220 px/s 巡航时，中间帧 0.04–0.20 s；前段短、后段留给回弹。
	var total := 0.0
	for i in RaceScript.PUFFER_FRAME_HOLD.size():
		var hold := float(RaceScript.PUFFER_FRAME_HOLD[i]) / float(RaceScript.PUFFER_FRAME_TOTAL)
		var sec := hold * RaceScript.PUFFER_EXPAND_DIST / SPEED
		total += sec
		ok = _check("hold_%d" % (i + 1), sec >= 0.04 and sec <= 0.20,
			"%.3f s" % sec) and ok
	ok = _check("expand_total", total >= 0.40 and total <= 0.50,
		"%.3f s" % total) and ok
	var pop_total := 0.0
	for i in 4:
		pop_total += float(RaceScript.PUFFER_FRAME_HOLD[i]) / float(RaceScript.PUFFER_FRAME_TOTAL) \
			* RaceScript.PUFFER_EXPAND_DIST / SPEED
	ok = _check("pop_under_030", pop_total <= 0.30, "%.3f s" % pop_total) and ok

	# 河豚视觉仍按原矩形和原浪线画，碰撞测试由 stage91 单独跑。
	var g := LevelData.build_group({"group": "probe_puffer", "zone": 1,
		"kind": "SURFACE_ROCK", "x": 1200.0, "w": 120.0, "identity": "sea_rock"})
	race.load_level([g], [])
	ok = _check("puffer_group", String(g.get("identity", "")) == "sea_rock",
		String(g.get("identity", ""))) and ok

	var comic := load("res://art_source/scene/generated/comic_beach.jpg") as Texture2D
	var comic_size := comic.get_size() if comic != null else Vector2.ZERO
	ok = _check("comic_beach_new", comic_size.x == 1920 and comic_size.y == 1080,
		str(comic_size)) and ok
	print("PUFFER ANIM: " + ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)


func _check(name: String, pass_condition: bool, detail: String) -> bool:
	print("  %s: %s (%s)" % [name, "PASS" if pass_condition else "FAIL", detail])
	return pass_condition
