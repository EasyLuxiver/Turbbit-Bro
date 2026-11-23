extends Node
## 尾迹连续录屏场景：水面→下潜→水下→出水→停止淡出。
## 用 Godot --write-movie 录制；不改任何参数。
const LevelData = preload("res://scripts/systems/level_data.gd")
var is_runner := false
var race: Node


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
	race.set_physics_process(false)
	race.set_process(false)
	race.load_level([], [])
	var surf: float = race.surface_ref()
	race.turtle.reset(Vector2(1200.0, surf))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	var x := 1200.0
	var dt := 1.0 / 60.0
	for f in 330:
		var t := float(f) * dt
		var y := surf
		var speed := 220.0
		if t < 1.0:
			y = surf
		elif t < 1.8:
			y = lerpf(surf, 484.0, smoothstep(0.0, 1.0, (t - 1.0) / 0.8))
		elif t < 3.0:
			y = 484.0
		elif t < 3.5:
			y = lerpf(484.0, surf, smoothstep(0.0, 1.0, (t - 3.0) / 0.5))
		else:
			y = surf
			speed = maxf(0.0, 220.0 * (1.0 - (t - 3.5) / 0.7))
			if t > 4.2:
				speed = 0.0
		x += speed * dt
		race.turtle.position = Vector2(x, y)
		race.turtle.speed = speed
		race.turtle.diving = y > surf + 12.0
		if race.cutout_rig != null:
			race.cutout_rig.sync_positions(race.turtle.position, race.rabbit.position)
		race._update_camera()
		race._tick_trail(dt)
		race.queue_redraw()
		await get_tree().process_frame
	get_tree().quit(0)
