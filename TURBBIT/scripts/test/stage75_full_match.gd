extends Node
## PHASE4：真实窗口整局跑通（脚本自动驾驶，不关判定、不关终点）。
## 记录：跑了多远、碰到什么、是否到结算；截图关键拍。

const FPS := 60.0
const CollisionResolver = preload("res://scripts/systems/collision_resolver.gd")
const LevelData = preload("res://scripts/systems/level_data.gd")
const Tuning = preload("res://scripts/systems/tuning.gd")
const MAX_SECONDS := 420.0

var is_runner := false
var race: Node
var shots_dir := ""
var used := {}
var max_x := 0.0
var finished := false
var failed_reason := ""
var captured := {}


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
	for i in 5:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_disable_hazards = false
	race.test_no_finish = false
	GameManager.set_control("turtle")
	GameManager.has_shifted = true
	# 先做一次腹部 SLIDE 探针（真实关卡里的礁石），再把乌龟放回起点跑整局。
	_probe_belly_slide()
	race.turtle.reset(Vector2(LevelData.RACE_START_X, Tuning.NEUTRAL_DEPTH))
	race.turtle.base_speed = 220.0
	race.turtle.speed = 220.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	GameManager.set_control("turtle")
	shots_dir = ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(shots_dir)
	var press_state := {}
	var steps := int(MAX_SECONDS * FPS)
	for i in steps:
		_drive(press_state)
		race._physics_process(1.0 / FPS)
		max_x = maxf(max_x, race.turtle.position.x)
		_note_mechanics()
		if i % 600 == 0:
			await get_tree().process_frame
		if GameManager.state == GameManager.GameState.RESULT:
			finished = true
			break
		if GameManager.state == GameManager.GameState.FAILED:
			failed_reason = GameManager.state_name() + " at x=%.0f" % race.turtle.position.x
			break
		if i % 300 == 0:
			print("  t=%.1f x=%.0f ctrl=%s accident=%s bonk=%d mount=%s" % [
				i / FPS, race.turtle.position.x, GameManager.current_control,
				GameManager.accident_state, race._bonk_streak, race.mount.state])
	Input.action_release("up")
	Input.action_release("down")
	await _capture("full_match_end")
	var ok: bool = finished and used.has("leap") and used.has("dive") \
		and used.has("hit") and used.has("block") and used.has("rescue") \
		and used.has("finish")
	print("FULL MATCH: %s finished=%s x=%.0f state=%s used=%s" % [
		"PASS" if ok else "FAIL", str(finished), max_x,
		GameManager.state_name(), str(used.keys())])
	if not ok:
		print("  failed_reason=%s" % failed_reason)
	print("TEST_STATUS: " + ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)


## 简单驾驶：看前方 320 px 内的障碍决定下潜/跃起；其余时间巡航。
func _drive(state: Dictionary) -> void:
	var x: float = race.turtle.position.x
	var rescuing: bool = GameManager.accident_state in ["RABBIT_WATER", "RABBIT_AIR"] 		or race.mount.state in ["RESCUING", "RESCUE_FALLING", "RESCUE_ACTIVE"]
	if rescuing:
		_set_action("down", false)
		_set_action("up", false)
		_pulse("pop", state)
		return
	# 救援后会把控制权交给兔子；整局用乌龟驾驶。
	if GameManager.current_control != "turtle":
		GameManager.set_control("turtle")
	var target := _next_group(x)
	var kind := String(target.get("kind", "")) if not target.is_empty() else ""
	var start := float(race._group_start(target)) if not target.is_empty() else 0.0
	var end := float(race._group_end(target)) if not target.is_empty() else 0.0
	var ahead := start - x
	var down := false
	var up := false
	match kind:
		"DIVE_GATE", "FLOATING_LOG":
			down = ahead < 300.0 and x < end + 80.0
		"SURFACE_ROCK", "HIGH_WALL", "LOW_BEAM":
			up = ahead < 240.0 and ahead > 40.0 and not state.has(kind + "@" + str(start))
		"LOW_BIRD":
			down = ahead < 220.0 and x < end + 60.0
		_:
			pass
	_set_action("down", down)
	_set_action("up", up)
	if up:
		state[kind + "@" + str(start)] = true


func _pulse(action: String, state: Dictionary) -> void:
	var n := int(state.get("pulse", 0)) + 1
	state["pulse"] = n
	_set_action(action, n % 18 < 3)


func _set_action(action: String, want: bool) -> void:
	if want and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not want and Input.is_action_pressed(action):
		Input.action_release(action)


func _next_group(x: float) -> Dictionary:
	var best: Dictionary = {}
	var best_x := INF
	for g in race.hazard_groups:
		var gs: float = race._group_start(g)
		if gs + 200.0 < x:
			continue
		if gs < best_x:
			best_x = gs
			best = g
	return best


func _note_mechanics() -> void:
	if race.turtle.leap_active:
		used["leap"] = true
		_capture_once("full_match_leap")
	if race.turtle.diving:
		used["dive"] = true
	if race._bonk_streak > 0:
		used["hit"] = true
		_capture_once("full_match_bonk")
	if race.turtle.shell_blocked:
		used["block"] = true
		_capture_once("full_match_block")
	if race.mount.state in ["RESCUE_FALLING", "RESCUE_ACTIVE", "CARRYING"]:
		used["rescue"] = true
	if race.finishing:
		used["finish"] = true
		_capture_once("full_match_finish")


## 腹部 SLIDE：力竭的壳从礁石下方沿下表面滑出（真实关卡里的礁石）。
func _probe_belly_slide() -> void:
	for g in race.hazard_groups:
		if String(g.get("kind", "")) != "SURFACE_ROCK":
			continue
		var rect: Rect2 = g["rects"][0]
		race.turtle.reset(Vector2(rect.get_center().x, rect.end.y - 12.0))
		race.turtle.stamina = 0.0
		race.turtle.stamina_exhausted_t = 1.5
		race.rabbit.reset()
		race.rabbit.attach(race.turtle.get_mount_point())
		race.mount.reset()
		race.mount.mark_riding()
		var slid := false
		var types: Array = []
		for c in race.turtle_contacts():
			types.append(int(c["type"]))
			if int(c["type"]) == CollisionResolver.SLIDE:
				slid = true
		print("  slide-probe kind=%s rect=%s body=%s types=%s" % [
			String(g.get("group", "")), str(rect), str(race.turtle.get_body_rect()),
			str(types)])
		race._resolve_turtle_solid()
		var clear: bool = not race.turtle.get_body_rect().intersects(rect)
		if slid and clear:
			used["slide"] = true
			print("  slide  rect=%s body=%s" % [str(rect),
				str(race.turtle.get_body_rect())])
		return


func _capture_once(name: String) -> void:
	if captured.has(name) or DisplayServer.get_name() == "headless":
		return
	captured[name] = true
	await _capture(name)


func _capture(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(shots_dir.path_join(name + ".png"))
		print("CAPTURE " + name)
