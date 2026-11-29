extends Node
## 音效触发取证：下潜 / 上浮 / 下蹲 / 撞浮木，逐个按真实输入触发并计数。
## 用法：Godot_v4.7-stable_win64_console.exe --headless --path TURBBIT res://scenes/audio_trigger_probe.tscn

const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")

var race
var _sfx: Array = []


func _ready() -> void:
	await get_tree().process_frame
	AudioManager.sound_played.connect(func(id: String) -> void: _sfx.append(id))
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race.turtle.reset(Vector2(2400.0, Tuning.NEUTRAL_DEPTH))
	race.rabbit.position = race.turtle.get_mount_point()
	await _frames(20)

	# 1) 乌龟下潜：按 ↓ 第一帧就该响。
	_sfx.clear()
	GameManager.set_control("turtle")
	await _frames(3)
	Input.action_press("down")
	await _frames(12)
	Input.action_release("down")
	await _frames(20)
	print("AUDIOTRIG dive=", _count("turtle_dive"),
		" surface=", _count("turtle_surface"))
	if _count("turtle_dive") < 1:
		print("AUDIOTRIG FAIL dive silent")

	# 2) 上浮：再按 ↓ 后再松开会产生一次上浮音。
	_sfx.clear()
	Input.action_press("down")
	await _frames(10)
	Input.action_release("down")
	await _frames(25)
	print("AUDIOTRIG surface_after=", _count("turtle_surface"))
	if _count("turtle_surface") < 1:
		print("AUDIOTRIG FAIL surface silent")

	# 3) 兔子下蹲：切回兔子，按住 ↓。
	_sfx.clear()
	GameManager.set_control("rabbit")
	race.mount.reset()
	race.mount.mark_riding()
	race.rabbit.attach(race.turtle.get_mount_point())
	await _frames(4)
	Input.action_press("down")
	await _frames(10)
	Input.action_release("down")
	await _frames(6)
	print("AUDIOTRIG crouch=", _count("rabbit_land"),
		" rabbit_state=", race.rabbit.state)
	if _count("rabbit_land") < 1:
		print("AUDIOTRIG FAIL crouch silent")

	# 4) 撞浮木：放到 log1 前 160 px，不给输入，等它撞。
	_sfx.clear()
	var log_x := 0.0
	for g in LevelDataScript.groups():
		if String(g.get("kind", "")) == "FLOATING_LOG":
			log_x = LevelDataScript.group_start(g)
			break
	GameManager.set_control("turtle")
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.reset(Vector2(log_x - 200.0, Tuning.NEUTRAL_DEPTH))
	race.rabbit.attach(race.turtle.get_mount_point())
	for i in 180:
		await get_tree().physics_frame
	print("AUDIOTRIG log_hit=", _count("log_hit"),
		" x=", snappedf(race.turtle.position.x, 1.0))
	if _count("log_hit") < 1:
		print("AUDIOTRIG FAIL log impact silent")
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _count(id: String) -> int:
	var n := 0
	for s in _sfx:
		if s == id:
			n += 1
	return n
