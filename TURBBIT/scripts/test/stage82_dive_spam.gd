extends Node
## 复现“连续按乌龟下潜”的卡顿：窗口化，每 0.12 s 按/放 ↓，记录帧时间和 FPS。
## 不关判定（只看表现/物理路径），但把世界终点推远，避免中途结算。

const FPS := 60.0

var is_runner := false
var race: Node
var max_ms := 0.0
var last_us := 0
var samples: Array[float] = []


func _ready() -> void:
	if not is_runner:
		var r := Node.new()
		r.set_script(get_script())
		r.set("is_runner", true)
		get_tree().root.add_child.call_deferred(r)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await _run()


func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	if last_us > 0:
		var ms := float(now - last_us) / 1000.0
		if ms > max_ms:
			max_ms = ms
	last_us = now


func _run() -> void:
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 5:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.set_physics_process(false)
	race.opening_active = false
	race.test_no_finish = true
	race.test_no_lessons = true
	race.test_no_mischief = true
	race.test_no_showtime = true
	race.test_disable_hazards = true
	race.world_end = 999999.0
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.current_control = "turtle"
	race.turtle.reset(Vector2(800.0, race.surface_ref()))
	race.turtle.base_speed = 0.0
	race.turtle.speed = 0.0
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	# 2 s 基线
	await _sample(2.0, false)
	var base_fps := _avg()
	max_ms = 0.0
	# 8 s 连按 ↓
	await _sample(8.0, true)
	var spam_fps := _avg()
	print("DIVE SPAM baseline_fps=%.1f spam_fps=%.1f max_frame_ms=%.1f impulses=%d" % [
		base_fps, spam_fps, max_ms, race._wave_impulses.size()])
	print("DIVE SPAM RESULT: " + ("PASS" if max_ms < 45.0 and spam_fps > 50.0 else "FAIL"))
	get_tree().quit(0)


func _sample(seconds: float, spam: bool) -> void:
	samples.clear()
	var t := 0.0
	var down := false
	while t < seconds:
		if spam:
			t += 1.0 / FPS
			var phase := fmod(t, 0.24)
			var want := phase < 0.12
			if want != down:
				down = want
				if down:
					Input.action_press("down")
				else:
					Input.action_release("down")
		race._physics_process(1.0 / FPS)
		race.queue_redraw()
		await get_tree().process_frame
		if not spam:
			t += 1.0 / FPS
		samples.append(Engine.get_frames_per_second())
	Input.action_release("down")


func _avg() -> float:
	if samples.is_empty():
		return 0.0
	var s := 0.0
	for v in samples:
		s += v
	return s / float(samples.size())
